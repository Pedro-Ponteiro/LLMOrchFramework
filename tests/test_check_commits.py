"""Tests for GitHub event commit selection."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ci-scripts"))

from check_commits import (  # noqa: E402
    ZERO_SHA,
    is_bootstrap_commit,
    revision_arguments,
)


class CommitRangeTests(unittest.TestCase):
    """Verify the commit selection rules."""

    def test_push(self) -> None:
        event = {"before": "a", "after": "b"}
        self.assertEqual(revision_arguments("push", event), ["a..b"])

    def test_pull_request(self) -> None:
        event = {"pull_request": {"base": {"sha": "a"}, "head": {"sha": "b"}}}
        self.assertEqual(revision_arguments("pull_request", event), ["a..b"])

    def test_new_branch(self) -> None:
        event = {
            "before": ZERO_SHA,
            "after": "b",
            "ref": "refs/heads/feature",
            "repository": {"default_branch": "main"},
        }
        self.assertEqual(
            revision_arguments("push", event),
            ["b", "--not", "refs/remotes/origin/main"],
        )

    def test_new_default_branch(self) -> None:
        event = {
            "before": ZERO_SHA,
            "after": "b",
            "ref": "refs/heads/main",
            "repository": {"default_branch": "main"},
        }
        self.assertEqual(revision_arguments("push", event), ["b"])

    def test_deleted_branch(self) -> None:
        self.assertEqual(revision_arguments("push", {"deleted": True}), [])

    def test_bootstrap_only_at_root(self) -> None:
        self.assertTrue(is_bootstrap_commit("Initial commit", []))
        self.assertFalse(is_bootstrap_commit("Initial commit", ["a"]))
        self.assertFalse(is_bootstrap_commit("Invalid message", []))
