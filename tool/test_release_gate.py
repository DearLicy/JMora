"""Release evidence gate: tests run before any packaging job."""
from copy import deepcopy
import unittest

from release_gate import PLATFORMS, REQUIRED, verify_evidence


class EvidenceTest(unittest.TestCase):
    def setUp(self):
        self.sha = "a" * 40
        self.tag = "v1.2.3"
        self.data = {
            "sha": self.sha,
            "tag": self.tag,
            "candidate_run": 123,
            "run_attempt": 2,
            "platforms": {
                name: {
                    "sha256": "b" * 64,
                    "features": {feature: {"status": "pass", "evidence": "fixture"}
                                 for feature in REQUIRED},
                }
                for name in PLATFORMS
            },
        }

    def verify(self, data):
        return verify_evidence(data, self.sha, self.tag, 123, 2)

    def test_all_platforms_pass(self):
        self.assertEqual(set(self.verify(self.data)), set(PLATFORMS))

    def test_wrong_candidate_or_version(self):
        for key, value in {"sha": "c" * 40, "tag": "v1.2.4", "candidate_run": 124,
                           "run_attempt": 1}.items():
            with self.subTest(key=key), self.assertRaises(ValueError):
                self.verify(dict(self.data, **{key: value}))

    def test_missing_ios(self):
        del self.data["platforms"]["ios"]
        with self.assertRaisesRegex(ValueError, "all five"):
            self.verify(self.data)

    def test_missing_feature(self):
        del self.data["platforms"]["android"]["features"][next(iter(REQUIRED))]
        with self.assertRaisesRegex(ValueError, "features missing"):
            self.verify(self.data)

    def test_skipped_failed_and_unsubstantiated(self):
        feature = next(iter(REQUIRED))
        for status, evidence in [("skip", "not run"), ("fail", "wrong result"), ("pass", " ")]:
            with self.subTest(status=status, evidence=evidence), self.assertRaises(ValueError):
                data = deepcopy(self.data)
                data["platforms"]["web"]["features"][feature] = {
                    "status": status, "evidence": evidence,
                }
                self.verify(data)

    def test_bad_package_hash(self):
        self.data["platforms"]["windows"]["sha256"] = "not a package hash"
        with self.assertRaisesRegex(ValueError, "missing package hash"):
            self.verify(self.data)


if __name__ == "__main__":
    unittest.main()
