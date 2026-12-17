# Python Project Template

A minimal, reusable Python project starter based on CI_CodeQuality.
Each generated repository owns its quality rules and GitHub Actions workflow,
so it can add domain-specific tests without depending on the template.

## Start a project

1. Select **Use this template** on GitHub and clone your new repository.
2. Install Git, PowerShell 5.1+ and [uv](https://docs.astral.sh/uv/getting-started/installation/).
3. Run the initializer from the clone:

```powershell
.\ci-scripts\Initialize-PythonProject.ps1
```

It derives the project name from the Git remote, customizes metadata, locks and
installs dependencies, installs hooks, validates the project and creates a
local Conventional Commit. Optional VS Code settings come from a separate
repository. Use `-SkipVSCode` when you do not need them or cannot clone the
private profile repository. No push is performed.

See [initialization and CI helpers](ci-scripts/README.md) for all parameters,
including `-WhatIf` and `-NoCommit`. Replace `app.py` and its example tests
with your project's implementation.

## Development

| Task | Command |
| --- | --- |
| Validate all files | `uv run --locked pre-commit run --all-files` |
| Apply safe lint fixes | `uv run --locked ruff check --fix .` |
| Format code | `uv run --locked ruff format .` |
| Run unit tests | `uv run --locked python -m unittest discover -s tests -v` |
| Interactive commit | `uv run --locked cz commit` |
| Audit dependencies | `uv run --locked pip-audit --local` |
| Add a dependency | `uv add package-name` |
| Add a dev dependency | `uv add --dev package-name` |

The commit-msg hook enforces Conventional Commits even if you use ordinary
`git commit`. Examples: `feat: add export`, `fix: handle missing input`,
`test: cover invalid input`, `docs: document setup`, `chore: update dependencies`.

Ruff replaces overlapping formatting, lint and import-sorting tools.
Commitizen can manage version changes and changelogs using `cz bump` when
you deliberately prepare a release; no automatic release or tag runs on push.

## Continuous integration

`.github/workflows/quality.yml` runs on pushes and pull requests. It validates
all files using the same pre-commit configuration and locked dependencies
as local development, checks introduced commit messages, runs unit tests,
and audits installed dependencies for known vulnerabilities.

Add project-specific tests in the workflow's Project tests job (for example,
integration tests or a Python/OS matrix). Keep the baseline checks in place.
For stronger enforcement, configure a ruleset or branch protection in your
new repository and require the relevant CI checks before merge. A template
copies files, not repository rulesets or GitHub settings.

## Project layout

- `pyproject.toml` / `uv.lock`: Python dependencies and tool configuration.
- `.pre-commit-config.yaml`: hooks shared by local development and CI.
- `.github/workflows/quality.yml`: independent, expandable CI workflow.
- `ci-scripts/check_commits.py`: validates introduced commits during CI.
- `ci-scripts/Initialize-PythonProject.ps1`: initializes new template-derived projects.
- `tests/`: unit tests, including tests for the commit validation helper.
- `AGENTS.md`: working agreement for developers and coding agents.
