"""Read-only integrity check for a local copy of the public research archive."""
import argparse
import hashlib
import json
import re
from pathlib import Path, PurePosixPath


def git_blob_sha1(data: bytes) -> str:
    header = f"blob {len(data)}\0".encode("ascii")
    return hashlib.sha1(header + data).hexdigest()


def verify(root: Path, manifest: dict) -> list[dict]:
    if manifest.get("schema_version") != 1 or manifest.get("algorithm") != "git-blob-sha1":
        raise ValueError("Unsupported manifest schema or algorithm")
    entries = manifest.get("files")
    if not isinstance(entries, list) or not entries:
        raise ValueError("Manifest files must be a nonempty list")
    root = root.resolve()
    seen = set()
    results = []
    for item in entries:
        if not isinstance(item, dict):
            raise ValueError("Invalid manifest entry")
        name, expected = item.get("path"), item.get("git_blob_sha1")
        if not isinstance(name, str) or not isinstance(expected, str):
            raise ValueError("Invalid manifest entry")
        rel = PurePosixPath(name)
        if (rel.is_absolute() or ".." in rel.parts or "\\" in name
                or ":" in name or rel.as_posix() != name
                or not rel.parts or rel.parts[0] not in {"upstream", "releases"}
                or name in seen or not re.fullmatch(r"[a-f0-9]{40}", expected)):
            raise ValueError(f"Invalid or duplicate manifest path/hash: {name}")
        seen.add(name)
        path = (root / name).resolve()
        if not path.is_relative_to(root):
            raise ValueError(f"Path outside archive: {name}")
        row = {"path": name, "expected": expected, "actual": None}
        try:
            if not path.is_file():
                row["status"] = "missing"
            else:
                row["actual"] = git_blob_sha1(path.read_bytes())
                row["status"] = "ok" if row["actual"] == expected else "mismatch"
        except OSError:
            row["status"] = "unreadable"
        results.append(row)
    return results


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    try:
        manifest = json.loads((args.root / "manifest.json").read_text(encoding="utf-8"))
        results = verify(args.root, manifest)
    except (OSError, ValueError, TypeError, AttributeError) as exc:
        print(json.dumps({"error": str(exc)}, ensure_ascii=True))
        return 2
    print(json.dumps({"files": results, "checked": len(results),
                      "ok": sum(row["status"] == "ok" for row in results)},
                     ensure_ascii=True, indent=2))
    return 0 if all(row["status"] == "ok" for row in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
