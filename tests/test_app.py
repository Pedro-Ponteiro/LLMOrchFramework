"""Example unit test."""

import unittest

from app import main


class AppTests(unittest.TestCase):
    """Application smoke tests."""

    def test_main(self) -> None:
        self.assertEqual(main(), "Hello, Python!")
