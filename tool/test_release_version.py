"""Candidate automation tests: a main version bump never publishes."""
import unittest

from release_version import select_tag, version_from_pubspec


class ReleaseVersionTest(unittest.TestCase):
    def test_ignores_build_number_and_other_pubspec_edits(self):
        current = version_from_pubspec("name: jmora\nversion: 0.8.26+50\n")
        previous = version_from_pubspec("name: jmora\nversion: 0.8.26+44\n")
        self.assertEqual(select_tag(current, previous=previous), "")

    def test_increasing_version_creates_candidate_label_only(self):
        self.assertEqual(select_tag("0.8.27", previous="0.8.26"), "v0.8.27")

    def test_prerelease_ordering_uses_numeric_identifiers(self):
        self.assertEqual(select_tag("0.8.27-rc.10", previous="0.8.27-rc.2"),
                         "v0.8.27-rc.10")
        self.assertEqual(select_tag("0.8.27", previous="0.8.27-rc.10"), "v0.8.27")

    def test_rejects_downgrade(self):
        with self.assertRaisesRegex(ValueError, "advance"):
            select_tag("0.8.26", previous="0.8.27")

    def test_rejects_manual_mismatch(self):
        with self.assertRaisesRegex(ValueError, "match"):
            select_tag("0.8.27", requested="v0.8.26")

    def test_requires_one_valid_version(self):
        for value in ["version: invalid", "version: 1.2.3\nversion: 1.2.4"]:
            with self.subTest(value=value), self.assertRaises(ValueError):
                version_from_pubspec(value)


if __name__ == "__main__":
    unittest.main()
