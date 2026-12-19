"""Unit tests on synthetic files; no network or third-party packages."""
import tempfile
import unittest
from pathlib import Path
from tools.verify_archive import git_blob_sha1, verify


def manifest(*items):
    return {"schema_version": 1, "algorithm": "git-blob-sha1", "files": list(items)}


def entry(path, data):
    return {"path": path, "git_blob_sha1": git_blob_sha1(data)}


class VerifyArchiveTest(unittest.TestCase):
    def test_known_git_hash(self):
        self.assertEqual(git_blob_sha1(b""), "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391")

    def test_matching_changed_and_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "upstream").mkdir()
            (root / "upstream/good").write_bytes(b"hello")
            (root / "upstream/changed").write_bytes(b"new")
            rows = verify(root, manifest(entry("upstream/good", b"hello"),
                                         entry("upstream/changed", b"old"),
                                         entry("upstream/missing", b"data")))
            self.assertEqual([x["status"] for x in rows], ["ok", "mismatch", "missing"])

    def test_traversal_and_duplicate(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            with self.assertRaises(ValueError):
                verify(root, manifest(entry("upstream/../outside", b"x")))
            item = entry("upstream/file", b"x")
            with self.assertRaises(ValueError):
                verify(root, manifest(item, item))

    def test_empty_manifest(self):
        with self.assertRaises(ValueError):
            verify(Path("."), manifest())


if __name__ == "__main__":
    unittest.main()
