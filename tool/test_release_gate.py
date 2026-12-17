"""Release evidence gate: tests run before any packaging job."""
from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from release_gate import PLATFORMS, REQUIRED, sha256, verify_artifacts, verify_evidence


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


class ArtifactTest(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.dist = Path(folder.name)
        self.sha = "a" * 40
        self.tag = "v1.2.3"
        self.platforms = {}
        for name, (extension, _) in PLATFORMS.items():
            package = self.dist / f"JMora-{self.tag}-{extension}"
            package.write_bytes(f"test archive fixture for {name}".encode())
            digest = sha256(package)
            package.with_name(package.name + ".sha256").write_text(
                f"{digest}  {package.name}\n"
            )
            (self.dist / f"BUILD_INFO-{name}.txt").write_text(
                f"JMora {self.tag}\ncommit={self.sha}\n"
            )
            self.platforms[name] = {"sha256": digest}

    def verify(self):
        verify_artifacts(self.dist, self.platforms, self.tag, self.sha)

    def test_verified_assets_get_a_deterministic_checksum_manifest(self):
        expected = "".join(
            f"{sha256(path)}  {path.name}\n" for path in sorted(self.dist.iterdir())
        )
        self.verify()
        self.assertEqual(
            (self.dist / "SHA256SUMS.txt").read_text(), expected
        )

    def test_altered_package_is_rejected_even_if_its_sidecar_was_updated(self):
        package = self.dist / f"JMora-{self.tag}-web.zip"
        package.write_bytes(b"different file than tested")
        package.with_name(package.name + ".sha256").write_text(
            f"{sha256(package)}  {package.name}\n"
        )
        with self.assertRaisesRegex(ValueError, "web: package differs"):
            self.verify()
        self.assertFalse((self.dist / "SHA256SUMS.txt").exists())

    def test_incorrect_sidecar_is_rejected(self):
        (self.dist / f"JMora-{self.tag}-android.apk.sha256").write_text("0" * 64)
        with self.assertRaisesRegex(ValueError, "android: package checksum sidecar"):
            self.verify()

    def test_wrong_build_commit_is_rejected(self):
        (self.dist / "BUILD_INFO-windows.txt").write_text(f"commit={'b' * 40}\n")
        with self.assertRaisesRegex(ValueError, "windows: build metadata"):
            self.verify()

    def test_missing_ios_package_is_rejected(self):
        (self.dist / f"JMora-{self.tag}-unsigned.ipa").unlink()
        with self.assertRaises(FileNotFoundError):
            self.verify()

    def test_unexpected_file_is_rejected(self):
        (self.dist / "unreviewed-file.txt").write_text("unexpected")
        with self.assertRaisesRegex(ValueError, "Unexpected files"):
            self.verify()


if __name__ == "__main__":
    unittest.main()
