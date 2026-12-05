#!/usr/bin/env python3
"""Create a checksum-pinned QNX test manifest from Bazel output artifacts."""
import argparse
import hashlib
import json
import os
import stat
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BAZEL_ROOT = (ROOT / "intrinsic-core" / "bazel-bin").absolute()
DEFAULTS = [
    ("intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep/shared_memory_lockstep_test", 4),
    ("intrinsic-core/bazel-bin/tests/qnx_workflow/qnx_workflow_smoke_test", 3),
]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", default=str(ROOT / "tests/qnx-test-manifest.json"))
    parser.add_argument(
        "--binary", action="append", metavar="PATH=COUNT",
        help="Bazel output path and expected GoogleTest count (repeatable)",
    )
    args = parser.parse_args()
    specs = args.binary or [f"{path}={count}" for path, count in DEFAULTS]
    entries = []
    for spec in specs:
        try:
            raw_path, raw_count = spec.rsplit("=", 1)
            expected_count = int(raw_count)
        except ValueError:
            parser.error(f"invalid --binary value {spec!r}; use PATH=COUNT")
        logical_path = Path(raw_path)
        if not logical_path.is_absolute():
            logical_path = ROOT / logical_path
        logical_path = logical_path.absolute()
        try:
            logical_path.relative_to(BAZEL_ROOT)
        except ValueError:
            parser.error(f"binary is outside Bazel output tree: {logical_path}")
        if not logical_path.is_file() or logical_path.is_symlink():
            parser.error(f"binary is not a regular file: {logical_path}")
        path = logical_path.resolve()
        if not path.is_file():
            parser.error(f"resolved binary is not a regular file: {path}")
        if not (path.stat().st_mode & stat.S_IXUSR):
            parser.error(f"binary is not executable: {logical_path}")
        entries.append({
            "path": str(logical_path.relative_to(ROOT)),
            "remote_name": path.name,
            "sha256": sha256(path),
            "expected_gtest_tests": expected_count,
        })
    manifest = {
        "schema_version": 1,
        "target": {"host": "192.168.122.63", "architecture": "x86_64"},
        "tests": entries,
    }
    output = Path(args.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {output} ({len(entries)} test artifact(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main())
