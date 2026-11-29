#!/usr/bin/env python3
"""Generate manifest.json for Lügat Risale-i Nur corpus and upload to Cloudflare R2."""

import argparse
import datetime
import gzip
import hashlib
import json
import os
import shutil
import subprocess
import sys


def build_manifest(repo_root: str, version: int) -> tuple[dict, str, str]:
    corpus_src = os.path.join(repo_root, "assets", "data", "risale_corpus.json.gz")
    if not os.path.exists(corpus_src):
        raise FileNotFoundError(f"Missing corpus file: {corpus_src}")

    with open(corpus_src, "rb") as fh:
        gz_bytes = fh.read()

    sha256_hex = hashlib.sha256(gz_bytes).hexdigest()
    decoded = json.loads(gzip.decompress(gz_bytes).decode("utf-8"))
    pack_count = len(decoded.get("packs", []))
    quote_count = len(decoded.get("quotes", []))

    dist_dir = os.path.join(repo_root, "cloud", "cuhela-api", "dist")
    os.makedirs(dist_dir, exist_ok=True)

    archive_name = f"risale_corpus_v{version}.json.gz"
    archive_out = os.path.join(dist_dir, archive_name)
    shutil.copyfile(corpus_src, archive_out)

    manifest = {
        "version": version,
        "file": archive_name,
        "sha256": sha256_hex,
        "sizeBytes": len(gz_bytes),
        "packCount": pack_count,
        "quoteCount": quote_count,
        "updatedAt": datetime.datetime.now(datetime.timezone.utc)
        .replace(microsecond=0)
        .isoformat(),
    }
    manifest_out = os.path.join(dist_dir, "manifest.json")
    with open(manifest_out, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, ensure_ascii=False, indent=2)
        fh.write("\n")

    return manifest, archive_out, manifest_out


def upload_to_r2(repo_root: str, bucket: str, items: list[tuple[str, str, str]]) -> int:
    worker_dir = os.path.join(repo_root, "cloud", "cuhela-api")
    for remote_key, local_path, content_type in items:
        cmd = [
            "npx",
            "--no-install",
            "wrangler",
            "r2",
            "object",
            "put",
            f"{bucket}/{remote_key}",
            "--file",
            local_path,
            "--content-type",
            content_type,
            "--remote",
        ]
        print(f"Uploading {remote_key} -> R2 {bucket} ...")
        res = subprocess.run(cmd, cwd=worker_dir, shell=(os.name == "nt"))
        if res.returncode != 0:
            print(f"ERROR: Failed to upload {remote_key}", file=sys.stderr)
            return res.returncode
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Publish Lügat corpus to Cloudflare R2")
    parser.add_argument("--version", type=int, default=4, help="Corpus version integer")
    parser.add_argument("--upload", action="store_true", help="Upload to R2 remote bucket")
    parser.add_argument("--bucket", default="cuhela-content", help="Target R2 bucket name")
    args = parser.parse_args()

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    manifest, archive_out, manifest_out = build_manifest(repo_root, args.version)
    print(
        f"Manifest ready: v{manifest['version']} | {manifest['packCount']} packs | "
        f"{manifest['quoteCount']} quotes | {manifest['sizeBytes']} bytes | "
        f"sha256={manifest['sha256'][:16]}..."
    )

    if not args.upload:
        return 0

    code = upload_to_r2(
        repo_root,
        args.bucket,
        [
            (manifest["file"], archive_out, "application/gzip"),
            ("manifest.json", manifest_out, "application/json; charset=utf-8"),
        ],
    )
    if code == 0:
        print("R2 corpus and manifest upload completed.")
    return code


if __name__ == "__main__":
    raise SystemExit(main())
