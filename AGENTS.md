# Development guidelines

- Read this file and the project README before making changes. Follow any more
  specific guidance in nested AGENTS.md files.
- Keep changes small, purposeful, and scoped to the requested feature. Prefer
  clear code, typed public interfaces, and focused tests to speculative abstractions.
- Use English for source code, documentation, identifiers, and commit messages.
- Use uv for Python dependencies; change pyproject.toml and commit uv.lock
  together. Do not store credentials or machine-specific paths in the repository.
- Keep initialization and CI helpers in ci-scripts/. Local .vscode/ settings
  are imported from VSCode-Configurations and must not be committed.
- Preserve the baseline quality controls in .pre-commit-config.yaml and the
  GitHub Actions workflow. Add project-specific checks as needed. Do not bypass
  hooks or weaken rules merely to make a check pass.
- Before each commit, run the relevant tests and the baseline checks:
  `uv run --locked pre-commit run --all-files` and
  `uv run --locked python -m unittest discover -s tests -v`.
- Commit at each coherent, tested milestone (one logical change per commit),
  rather than by a fixed time interval or after every edit. Use Conventional
  Commits through Commitizen, e.g. `feat(parser): support JSON input`.
- Never include unrelated changes or rewrite existing history without approval.
  Do not push, publish releases, or bump versions unless authorized.
- Update documentation and tests when observable behavior changes. Report any
  failing or unexecuted checks honestly.
