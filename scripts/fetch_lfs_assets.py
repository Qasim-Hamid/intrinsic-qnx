#!/usr/bin/env python3
"""Fetch the Git LFS objects for pointer files under a directory (no git-lfs).

Usage: fetch_lfs.py REPO_ROOT SUBDIR DOWNLOAD_DIR
Verifies size and SHA-256, then replaces each pointer file in place.
"""
import hashlib, json, pathlib, re, sys, urllib.request

URL = "https://github.com/intrinsic-ai/intrinsic-core.git/info/lfs/objects/batch"
root, sub, dl = pathlib.Path(sys.argv[1]), sys.argv[2], pathlib.Path(sys.argv[3])
pointers = {}
for path in sorted((root / sub).rglob("*")):
    if path.is_file() and path.stat().st_size < 200:
        m = re.match(rb"version https://git-lfs\S+\noid sha256:([0-9a-f]{64})\nsize (\d+)\n", path.read_bytes())
        if m:
            pointers.setdefault((m[1].decode(), int(m[2])), []).append(path)
total = sum(size for _, size in pointers)
print(f"{len(pointers)} objects, {total / 1e6:.1f} MB")
if not pointers:
    sys.exit(0)
if total > 50e6:
    sys.exit("refusing: more than 50 MB")
body = json.dumps({"operation": "download", "transfers": ["basic"],
                   "objects": [{"oid": o, "size": s} for o, s in pointers]}).encode()
headers = {"Accept": "application/vnd.git-lfs+json", "Content-Type": "application/vnd.git-lfs+json", "User-Agent": "lfs-fetch"}
reply = json.load(urllib.request.urlopen(urllib.request.Request(URL, body, headers), timeout=60))
done = 0
for obj in reply["objects"]:
    action = obj.get("actions", {}).get("download")
    if action is None:
        sys.exit(f"no download for {obj['oid']}: {obj.get('error')}")
    request = urllib.request.Request(action["href"], headers=action.get("header", {}))
    data = urllib.request.urlopen(request, timeout=120).read()
    key = (obj["oid"], len(data))
    if hashlib.sha256(data).hexdigest() != obj["oid"] or key not in pointers:
        sys.exit(f"checksum or size mismatch for {obj['oid']}")
    (dl / obj["oid"]).write_bytes(data)
    for path in pointers[key]:
        path.write_bytes(data)
        done += 1
        print(path.relative_to(root))
print(f"replaced {done} pointer files")
