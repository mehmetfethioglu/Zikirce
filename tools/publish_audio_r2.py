#!/usr/bin/env python3
"""Pack Cühela TTS .m4a clips into an indexed binary bundle and upload to Cloudflare R2."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

BUNDLE_NAME = "cuhela_audio_v1.bin"
INDEX_NAME = "cuhela_audio_v1.idx.json"


def build_audio_bundle(repo_root: Path) -> tuple[dict, Path, Path]:
    """Concatenate word/meaning .m4a clips and emit compact byte-range index."""
    audio_root = repo_root / "tools" / "tts_corpus_out"
    manifest_path = audio_root / "audio_manifest.json"
    if not manifest_path.exists():
        raise FileNotFoundError(f"Missing audio manifest: {manifest_path}")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    entries = manifest.get("entries", [])
    if not entries:
        raise ValueError("Audio manifest contains no entries.")

    dist_dir = repo_root / "cloud" / "cuhela-api" / "dist"
    dist_dir.mkdir(parents=True, exist_ok=True)
    bundle_out = dist_dir / BUNDLE_NAME
    index_out = dist_dir / INDEX_NAME

    clips_index: dict[str, list[int]] = {}
    offset = 0
    with bundle_out.open("wb") as bin_fh:
        for entry in entries:
            audio_id = str(entry["audio_id"])
            for kind_prefix, rel_key in (("w", "word_rel"), ("m", "meaning_rel")):
                rel_path = str(entry[rel_key])
                clip_path = audio_root / rel_path
                if not clip_path.exists():
                    raise FileNotFoundError(f"Missing audio clip: {clip_path}")
                raw = clip_path.read_bytes()
                if not raw:
                    raise ValueError(f"Empty audio clip: {clip_path}")
                bin_fh.write(raw)
                clips_index[f"{kind_prefix}/{audio_id}"] = [offset, len(raw)]
                offset += len(raw)

    index_payload = {"v": 1, "c": clips_index}
    index_out.write_text(
        json.dumps(index_payload, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    summary = {
        "clipCount": len(clips_index),
        "bundleBytes": offset,
        "indexBytes": index_out.stat().st_size,
    }
    return summary, bundle_out, index_out


def upload_to_r2(repo_root: Path, bucket: str, items: list[tuple[str, Path, str]]) -> int:
    """Upload bundle and index objects to remote Cloudflare R2 bucket via wrangler."""
    worker_dir = repo_root / "cloud" / "cuhela-api"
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
            str(local_path),
            "--content-type",
            content_type,
            "--remote",
        ]
        print(f"Uploading {remote_key} ({local_path.stat().st_size} bytes) -> R2 {bucket} ...")
        res = subprocess.run(cmd, cwd=worker_dir, shell=(os.name == "nt"))
        if res.returncode != 0:
            print(f"ERROR: Failed to upload {remote_key}", file=sys.stderr)
            return res.returncode
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Bundle and publish Cühela TTS clips to R2")
    parser.add_argument("--upload", action="store_true", help="Upload bundle & index to R2 remote bucket")
    parser.add_argument("--bucket", default="cuhela-content", help="Target R2 bucket name")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    summary, bundle_out, index_out = build_audio_bundle(repo_root)
    print(
        f"Audio bundle ready: {summary['clipCount']} clips | "
        f"bundle={summary['bundleBytes'] / (1024 * 1024):.2f} MB | "
        f"index={summary['indexBytes'] / 1024:.1f} KB"
    )

    if not args.upload:
        return 0

    code = upload_to_r2(
        repo_root,
        args.bucket,
        [
            (BUNDLE_NAME, bundle_out, "application/octet-stream"),
            (INDEX_NAME, index_out, "application/json; charset=utf-8"),
        ],
    )
    if code == 0:
        print("R2 audio bundle and index upload completed.")
    return code


if __name__ == "__main__":
    raise SystemExit(main())
