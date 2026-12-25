#!/usr/bin/env python3
"""Schnelle Tests für die Beta-Versionsregeln."""

import unittest

from version import next_beta_version, parse_beta_version, replace_xcode_versions


class VersionTests(unittest.TestCase):
    def test_last_number_increments_by_one(self) -> None:
        self.assertEqual(next_beta_version("0.0.0.1"), "0.0.0.2")
        self.assertEqual(next_beta_version("0.0.0.299"), "0.0.0.300")

    def test_last_number_has_no_artificial_upper_limit(self) -> None:
        self.assertEqual(
            next_beta_version("0.0.0.999999999999999999999"),
            "0.0.0.1000000000000000000000",
        )

    def test_only_beta_versions_are_accepted(self) -> None:
        for value in ("1.0.0.1", "0.1.0.1", "0.0.1.1", "0.0.0.0", "0.0.0.01", "1.0"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                parse_beta_version(value)

    def test_xcode_debug_and_release_are_synchronized(self) -> None:
        project = (
            "MARKETING_VERSION = 1.0; CURRENT_PROJECT_VERSION = 1;\n"
            "MARKETING_VERSION = 1.0; CURRENT_PROJECT_VERSION = 1;\n"
        )
        updated = replace_xcode_versions(project, "0.0.0.7")
        self.assertEqual(updated.count("MARKETING_VERSION = 0.0.0.7;"), 2)
        self.assertEqual(updated.count("CURRENT_PROJECT_VERSION = 7;"), 2)

    def test_exact_restore_does_not_increment(self) -> None:
        project = (
            "MARKETING_VERSION = 0.0.0.9; CURRENT_PROJECT_VERSION = 9;\n"
            "MARKETING_VERSION = 0.0.0.9; CURRENT_PROJECT_VERSION = 9;\n"
        )
        restored = replace_xcode_versions(project, "0.0.0.1")
        self.assertEqual(restored.count("MARKETING_VERSION = 0.0.0.1;"), 2)
        self.assertEqual(restored.count("CURRENT_PROJECT_VERSION = 1;"), 2)


if __name__ == "__main__":
    unittest.main()
