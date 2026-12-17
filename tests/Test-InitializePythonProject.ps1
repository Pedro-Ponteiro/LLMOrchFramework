#Requires -Version 5.1
# Integration test: use isolated local Git repositories, no private profile access.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Run-Git {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed: $LASTEXITCODE" }
}

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$temp = Join-Path ([IO.Path]::GetTempPath()) ("template-test-" + [guid]::NewGuid())
$project = Join-Path $temp 'project'
$configs = Join-Path $temp 'configs'
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    Run-Git -c core.autocrlf=false clone --quiet --local -- $root $project
    Run-Git -C $project remote set-url origin 'https://github.com/example/Example_Project.git'
    Run-Git -C $project config user.name 'Template CI'
    Run-Git -C $project config user.email 'ci@example.invalid'
    Run-Git -C $project config core.autocrlf false

    New-Item -ItemType Directory -Path (Join-Path $configs 'profiles/python') -Force | Out-Null
    Run-Git -C $configs init --quiet
    Run-Git -C $configs config user.name 'Template CI'
    Run-Git -C $configs config user.email 'ci@example.invalid'
    Set-Content -LiteralPath (Join-Path $configs 'profiles/python/settings.json') -Value '{"editor.tabSize": 4}'
    Set-Content -LiteralPath (Join-Path $configs 'profiles/python/extensions.json') -Value '{"recommendations": []}'
    Run-Git -C $configs add .
    Run-Git -C $configs commit --quiet -m 'test: add profile fixture'
    $ref = (Run-Git -C $configs rev-parse HEAD).Trim()
    $start = (Run-Git -C $project rev-parse HEAD).Trim()
    $initializer = Join-Path $project 'ci-scripts/Initialize-PythonProject.ps1'
    $metadata = Join-Path $project 'pyproject.toml'
    $settings = Join-Path $project '.vscode/settings.json'

    & $initializer -SkipVSCode -WhatIf
    Assert-True ((Run-Git -C $project rev-parse HEAD).Trim() -eq $start) 'WhatIf committed.'
    Assert-True (@(Run-Git -C $project status --porcelain).Count -eq 0) 'WhatIf changed files.'

    & $initializer -VSCodeRepository $configs -VSCodeRef $ref
    Assert-True ((Get-Content -Raw -LiteralPath $metadata) -match 'name = "example-project"') 'Project name not normalized.'
    Assert-True ((Get-Content -Raw -LiteralPath (Join-Path $project 'README.md')) -match '^# Example_Project') 'README was not personalized.'
    Assert-True ((Run-Git -C $project log -1 --format=%s).Trim() -eq 'chore: initialize project') 'Missing initial commit.'
    Assert-True (Test-Path -LiteralPath $settings) 'Editor settings were not copied.'
    Assert-True (@(Run-Git -C $project status --porcelain).Count -eq 0) 'Initialization left uncommitted changes.'

    $first = (Run-Git -C $project rev-parse HEAD).Trim()
    Set-Content -LiteralPath $settings -Value '{"editor.tabSize": 2}'
    & $initializer -VSCodeRepository $configs -VSCodeRef $ref
    Assert-True ((Run-Git -C $project rev-parse HEAD).Trim() -eq $first) 'Rerun created a duplicate commit.'
    Assert-True ((Get-Content -Raw -LiteralPath $settings) -match '"editor.tabSize": 2') 'Rerun overwrote local settings.'
    Write-Host 'Initializer integration test passed.'
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
