# Repository initialization and CI helpers

## Initialize a new project

Create a repository with **Use this template**, clone it, and install Git,
PowerShell 5.1+ and uv. From the clone, run:

```powershell
.\ci-scripts\Initialize-PythonProject.ps1
```

The script uses the origin repository name by default, normalizes the Python
distribution name, personalizes the README and changelog, synchronizes the
Python version and lockfile, installs Git hooks and validates the project.
It then creates `chore: initialize project` locally. It never pushes.

Optional parameters:

| Parameter | Purpose |
| --- | --- |
| `-ProjectName "OrchStarter"` | Override the origin-derived name. |
| `-PythonVersion "3.13"` | Choose Python 3.12–3.15 for a fresh project. |
| `-SkipVSCode` | Skip the optional editor setup. |
| `-VSCodeProfile "python"` | Choose a profile from the configs repository. |
| `-VSCodeRepository` | Override the Git repository containing editor profiles. |
| `-VSCodeRef` | Override the pinned full Git commit SHA. |
| `-NoCommit` | Leave changes for manual review and commit. |
| `-WhatIf` | Preview initialization without writing or cloning. |

The default editor repository is
[VSCode-Configurations](https://github.com/Pedro-Ponteiro/VSCode-Configurations).
It is private and requires your normal Git authentication (e.g. Git Credential
Manager). The initializer clones the pinned revision, validates the JSON, copies
only missing `settings.json` and `extensions.json` files to the ignored local
`.vscode/` directory, then removes the temporary clone. No extensions are installed
automatically. Existing editor files are preserved.

A clean Git worktree is required. Rerunning the initializer after a successful
initialization preserves project metadata and existing editor settings; it
checks dependencies and hooks again without creating duplicate commits. If a
validation fails after metadata changes, no commit is created. Review the diff
and resolve the error before committing or reverting those changes manually.
The initializer does not reset your worktree or discard user changes.

## CI

`check_commits.py` checks introduced Git commits with Commitizen. The workflow
runs the same hooks as local development and tests the project's code.
