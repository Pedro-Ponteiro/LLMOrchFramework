"""Validate GitHub push and pull request commits with Commitizen."""

import json
import os
import subprocess
import sys
from pathlib import Path

ZERO_SHA = "0" * 40


def git(*args: str) -> str:
    """Run a Git command without shell interpolation."""
    return subprocess.check_output(  # noqa: S603
        ["git", *args],  # noqa: S607
        text=True,
    ).strip()


def revision_arguments(event_name: str, event: dict) -> list[str]:
    """Select commits introduced by this push or pull request."""
    if event_name == "pull_request":
        pr = event["pull_request"]
        return [f"{pr['base']['sha']}..{pr['head']['sha']}"]
    if event_name != "push":
        raise ValueError(f"Unsupported event: {event_name}")
    if event.get("deleted"):
        return []
    before, after = event["before"], event["after"]
    if before != ZERO_SHA:
        return [f"{before}..{after}"]
    default = event["repository"]["default_branch"]
    if event["ref"] == f"refs/heads/{default}":
        return [after]
    # New branch: exclude commits already in the default branch.
    return [after, "--not", f"refs/remotes/origin/{default}"]


def is_bootstrap_commit(message: str, parents: list[str]) -> bool:
    """Allow the GitHub-generated initial commit only at the root."""
    return message == "Initial commit" and not parents


def main() -> int:
    """Return a nonzero exit code for any invalid commit message."""
    event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())
    revisions = revision_arguments(os.environ["GITHUB_EVENT_NAME"], event)
    if not revisions:
        return 0
    commits = git("rev-list", "--reverse", *revisions).splitlines()
    failed = False
    for sha in commits:
        message = git("show", "-s", "--format=%B", sha)
        parents = git("show", "-s", "--format=%P", sha).split()
        if is_bootstrap_commit(message, parents):
            print(f"Skipping GitHub-generated root commit: {sha}")
            continue
        print(f"Checking commit {sha}", flush=True)
        result = subprocess.run(  # noqa: S603
            [sys.executable, "-m", "commitizen", "check", "--message", message],
            check=False,
        )
        failed = failed or result.returncode != 0
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
