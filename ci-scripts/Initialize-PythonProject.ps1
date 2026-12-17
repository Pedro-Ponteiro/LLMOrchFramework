#Requires -Version 5.1
<#
.SYNOPSIS
Personalize a clean repository created from Python-Project-Template.
.DESCRIPTION
Initializes metadata, locked dependencies, local Git hooks, and optional VS Code
workspace settings. Creates a Conventional Commit by default. Never pushes.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidatePattern('^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$')]
    [string]$ProjectName,

    [ValidateSet('3.12', '3.13', '3.14', '3.15')]
    [string]$PythonVersion,

    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]*$')]
    [string]$VSCodeProfile = 'python',

    [string]$VSCodeRepository = 'https://github.com/Pedro-Ponteiro/VSCode-Configurations.git',

    [ValidatePattern('^[a-fA-F0-9]{40}$')]
    [string]$VSCodeRef = 'eb938f97c7555c6ef3fdcc1266bd366f865d5a03',

    [switch]$SkipVSCode,
    [switch]$NoCommit
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-Checked {
    param([string]$Command, [string[]]$Arguments)
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Command failed with exit code $LASTEXITCODE."
    }
}

function Write-Utf8 {
    param([string]$Path, [string]$Text)
    [IO.File]::WriteAllText($Path, $Text, [Text.UTF8Encoding]::new($false))
}

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$staging = $null
Push-Location $root
try {
    Get-Command git, uv -ErrorAction Stop | Out-Null
    $gitRoot = (Invoke-Checked git @('rev-parse', '--show-toplevel')).Trim()
    if ((Resolve-Path $gitRoot).Path -ne $root) {
        throw 'Run the initializer from its original repository.'
    }
    $origin = (Invoke-Checked git @('remote', 'get-url', 'origin')).Trim()
    $repoName = (($origin.TrimEnd('/') -split '[/\\:]')[-1] -replace '\.git$', '')
    if ($repoName -ieq 'Python-Project-Template') {
        throw 'Create and clone a new repository from the template first.'
    }
    if (-not $ProjectName) { $ProjectName = $repoName }
    if ($ProjectName -notmatch '^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$') {
        throw 'Provide a valid -ProjectName (letters, digits, dots, underscores or hyphens).'
    }
    $slug = ($ProjectName -replace '[-_.]+', '-').ToLowerInvariant()
    if ($slug -eq 'python-project-template') { throw 'Choose a project-specific name.' }

    $dirty = @(Invoke-Checked git @('status', '--porcelain', '--untracked-files=all'))
    if ($dirty.Count -gt 0) {
        throw 'The Git worktree must be clean. Commit or resolve existing changes first.'
    }
    $projectFile = Join-Path $root 'pyproject.toml'
    $versionFile = Join-Path $root '.python-version'
    $workflowFile = Join-Path $root '.github/workflows/quality.yml'
    $readmeFile = Join-Path $root 'README.md'
    $changelogFile = Join-Path $root 'CHANGELOG.md'
    $metadata = [IO.File]::ReadAllText($projectFile)
    $match = [regex]::Match($metadata, '(?m)^name = "([^"]+)"\s*$')
    if (-not $match.Success) { throw 'Cannot identify the project name in pyproject.toml.' }
    $currentName = $match.Groups[1].Value
    $isTemplate = $currentName -eq 'python-project-template'
    if (-not $isTemplate -and $currentName -ne $slug) {
        throw "This repository is already initialized as '$currentName'."
    }
    $currentVersion = [IO.File]::ReadAllText($versionFile).Trim()
    if (-not $PythonVersion) { $PythonVersion = $currentVersion }
    if (-not $isTemplate -and $PythonVersion -ne $currentVersion) {
        throw 'An initialized project must change its Python version explicitly in its configuration.'
    }
    if (-not $PSCmdlet.ShouldProcess($root, "Initialize $ProjectName (Python $PythonVersion)")) {
        return
    }

    # Stage only the known JSON files, using Git's existing credential helper.
    $profileFiles = @('settings.json', 'extensions.json')
    $editorDir = Join-Path $root '.vscode'
    $missing = @($profileFiles | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $editorDir $_))
    })
    if (-not $SkipVSCode -and $missing.Count -gt 0) {
        $staging = Join-Path ([IO.Path]::GetTempPath()) ("vscode-config-" + [guid]::NewGuid())
        Invoke-Checked git @('clone', '--quiet', '--no-checkout', '--', $VSCodeRepository, $staging)
        Invoke-Checked git @('-C', $staging, 'checkout', '--quiet', '--detach', $VSCodeRef)
        $profileDir = Join-Path $staging ("profiles/" + $VSCodeProfile)
        foreach ($file in $missing) {
            $candidate = Join-Path $profileDir $file
            if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
                throw "Profile file missing: $file"
            }
            Get-Content -Raw -LiteralPath $candidate | ConvertFrom-Json | Out-Null
        }
    }

    if ($isTemplate) {
        $readme = [IO.File]::ReadAllText($readmeFile)
        $development = $readme.IndexOf('## Development')
        if (-not $readme.StartsWith('# Python Project Template') -or $development -lt 0) {
            throw 'The README does not match the template layout; personalize it manually.'
        }
        $workflow = [IO.File]::ReadAllText($workflowFile)
        $changelog = [IO.File]::ReadAllText($changelogFile)
        $ruffVersion = $PythonVersion.Replace('.', '')
        $metadata = $metadata.Replace('name = "python-project-template"', "name = `"$slug`"")
        $metadata = $metadata.Replace('description = "A reusable Python project starter."', "description = `"$ProjectName project.`"")
        $metadata = $metadata -replace '(?m)^requires-python = "[^"]+"', "requires-python = `">=$PythonVersion`""
        $metadata = $metadata -replace '(?m)^target-version = "[^"]+"', "target-version = `"py$ruffVersion`""
        $workflow = $workflow.Replace("--python $currentVersion", "--python $PythonVersion")
        $header = "# $ProjectName" + "`n`n$ProjectName project.`n`n" +
            "## Setup`n`n" +
            'Install [uv](https://docs.astral.sh/uv/getting-started/installation/) and run:' + "`n`n" +
            '```powershell' + "`nuv sync --locked`nuv run --locked pre-commit install`n" +
            '```' + "`n`n" +
            'Optional local editor setup: rerun the initializer on a clean worktree.' + "`n" +
            'See `ci-scripts/README.md` for details.' + "`n`n"
        Write-Utf8 $projectFile $metadata
        Write-Utf8 $versionFile "$PythonVersion`n"
        Write-Utf8 $workflowFile $workflow
        Write-Utf8 $readmeFile ($header + $readme.Substring($development))
        Write-Utf8 $changelogFile ($changelog.Replace(
            'Initial Python project template with shared local and CI quality checks.',
            "Initialize $ProjectName with shared local and CI quality checks."))
    }

    if ($isTemplate) { Invoke-Checked uv @('lock', '--python', $PythonVersion) }
    Invoke-Checked uv @('sync', '--locked', '--python', $PythonVersion)
    Invoke-Checked uv @('run', '--locked', 'pre-commit', 'install')
    Invoke-Checked uv @('run', '--locked', 'pre-commit', 'run', '--all-files')
    Invoke-Checked uv @('run', '--locked', 'python', '-m', 'unittest', 'discover', '-s', 'tests', '-v')
    Invoke-Checked uv @('run', '--locked', 'pip-audit', '--local')

    if ($staging) {
        New-Item -ItemType Directory -Path $editorDir -Force | Out-Null
        foreach ($file in $missing) {
            # Copy without replacing any file created while validation was running.
            [IO.File]::Copy((Join-Path $profileDir $file), (Join-Path $editorDir $file), $false)
        }
    }

    if ($isTemplate -and -not $NoCommit) {
        Invoke-Checked git @('add', '--', 'pyproject.toml', 'uv.lock', '.python-version',
            'README.md', 'CHANGELOG.md', '.github/workflows/quality.yml')
        Invoke-Checked git @('commit', '-m', 'chore: initialize project')
    }
    Write-Host "Project '$ProjectName' is ready. Nothing was pushed."
}
finally {
    if ($staging -and (Test-Path -LiteralPath $staging)) {
        Remove-Item -LiteralPath $staging -Recurse -Force
    }
    Pop-Location
}
