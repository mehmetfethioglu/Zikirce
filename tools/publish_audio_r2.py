#!/usr/bin/env python3
"""Pack Cühela TTS .m4a clips into sharded binary bundles and upload to Cloudflare R2."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

LEGACY_KEYS = ("cuhela_audio_v1.bin", "cuhela_audio_v1.idx.json")


def _shard_name(version: int, part_idx: int) -> str:
    return f"cuhela_audio_v{version}_p{part_idx}.bin"


def _index_name(version: int) -> str:
    return f"cuhela_audio_v{version}.idx.json"


def build_audio_bundle(
    repo_root: Path,
    audio_root: Path,
    bundle_version: int = 2,
    max_shard_bytes: int = 100 * 1024 * 1024,
) -> tuple[dict, list[Path], Path]:
    """Concatenate word/meaning .m4a clips into bounded shards + compact v2 index."""
    manifest_path = audio_root / "audio_manifest.json"
    if not manifest_path.exists():
        raise FileNotFoundError(f"Missing audio manifest: {manifest_path}")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    entries = manifest.get("entries", [])
    if not entries:
        raise ValueError("Audio manifest contains no entries.")

    dist_dir = repo_root / "cloud" / "cuhela-api" / "dist"
    dist_dir.mkdir(parents=True, exist_ok=True)
    for stale in dist_dir.glob(f"cuhela_audio_v{bundle_version}_p*.bin"):
        stale.unlink()

    parts: list[str] = []
    shard_paths: list[Path] = []
    clips_index: dict[str, list[int]] = {}
    part_idx, offset, total_bytes = 0, 0, 0
    bin_fh = None

    def _open_shard(idx: int):
        name = _shard_name(bundle_version, idx)
        p = dist_dir / name
        parts.append(name)
        shard_paths.append(p)
        return p.open("wb")

    try:
        bin_fh = _open_shard(0)
        for entry in entries:
            audio_id = str(entry["audio_id"])
            for kind_prefix, rel_key in (("w", "word_rel"), ("m", "meaning_rel")):
                clip_path = audio_root / str(entry[rel_key])
                if not clip_path.exists():
                    raise FileNotFoundError(f"Missing audio clip: {clip_path}")
                raw = clip_path.read_bytes()
                if not raw:
                    raise ValueError(f"Empty audio clip: {clip_path}")
                if offset > 0 and offset + len(raw) > max_shard_bytes:
                    bin_fh.close()
                    part_idx += 1
                    offset = 0
                    bin_fh = _open_shard(part_idx)
                bin_fh.write(raw)
                clips_index[f"{kind_prefix}/{audio_id}"] = [part_idx, offset, len(raw)]
                offset += len(raw)
                total_bytes += len(raw)
    finally:
        if bin_fh is not None and not bin_fh.closed:
            bin_fh.close()

    index_out = dist_dir / _index_name(bundle_version)
    index_payload = {"v": bundle_version, "p": parts, "c": clips_index}
    index_out.write_text(
        json.dumps(index_payload, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    summary = {
        "clipCount": len(clips_index),
        "shardSizes": [(p.name, p.stat().st_size) for p in shard_paths],
        "bundleBytes": total_bytes,
        "indexBytes": index_out.stat().st_size,
    }
    return summary, shard_paths, index_out


def _run_wrangler_r2(worker_dir: Path, args: list[str]) -> int:
    cmd = ["npx", "--no-install", "wrangler", "r2", "object", *args, "--remote"]
    res = subprocess.run(cmd, cwd=worker_dir, shell=(os.name == "nt"))
    return res.returncode


def upload_to_r2(repo_root: Path, bucket: str, items: list[tuple[str, Path, str]]) -> int:
    """Upload shards first and index last so index never references missing shards."""
    worker_dir = repo_root / "cloud" / "cuhela-api"
    for remote_key, local_path, content_type in items:
        sz_mb = local_path.stat().st_size / (1024 * 1024)
        print(f"Uploading {remote_key} ({sz_mb:.2f} MiB) -> R2 {bucket} ...", flush=True)
        code = _run_wrangler_r2(
            worker_dir,
            ["put", f"{bucket}/{remote_key}", "--file", str(local_path), "--content-type", content_type],
        )
        if code != 0:
            print(f"ERROR: Failed to upload {remote_key}", file=sys.stderr)
            return code
    return 0


def delete_legacy_v1(repo_root: Path, bucket: str) -> int:
    """Remove legacy v1 R2 bundle objects after v2 is verified live."""
    worker_dir = repo_root / "cloud" / "cuhela-api"
    for remote_key in LEGACY_KEYS:
        print(f"Deleting legacy {bucket}/{remote_key} ...", flush=True)
        code = _run_wrangler_r2(worker_dir, ["delete", f"{bucket}/{remote_key}"])
        if code != 0:
            print(f"WARN: Failed deleting {remote_key} (may already be removed)", file=sys.stderr)
            return code
    return 0


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description="Bundle and publish sharded Cühela TTS clips to R2")
    p.add_argument("--audio-root", default="tools/tts_corpus_out_v4")
    p.add_argument("--bundle-version", type=int, default=2)
    p.add_argument("--max-shard-mb", type=int, default=100)
    p.add_argument("--upload", action="store_true", help="Upload shards & index to R2 remote bucket")
    p.add_argument("--delete-legacy", action="store_true", help="Delete legacy v1 bundle & index from R2")
    p.add_argument("--bucket", default="cuhela-content", help="Target R2 bucket name")
    args = p.parse_args(argv)

    repo_root = Path(__file__).resolve().parent.parent
    if args.delete_legacy and not args.upload:
        return delete_legacy_v1(repo_root, args.bucket)

    audio_root = Path(args.audio_root)
    if not audio_root.is_absolute():
        audio_root = repo_root / audio_root
    summary, shard_paths, index_out = build_audio_bundle(
        repo_root,
        audio_root=audio_root,
        bundle_version=args.bundle_version,
        max_shard_bytes=max(1, args.max_shard_mb) * 1024 * 1024,
    )
    shard_desc = ", ".join(f"{n}={sz / (1024 * 1024):.1f} MiB" for n, sz in summary["shardSizes"])
    print(
        f"Audio v{args.bundle_version} ready: {summary['clipCount']:,} clips | "
        f"{len(shard_paths)} shards ({shard_desc}) | "
        f"total={summary['bundleBytes'] / (1024 * 1024):.2f} MiB | "
        f"index={summary['indexBytes'] / 1024:.1f} KB"
    )
    if not args.upload:
        return 0

    items = [(p.name, p, "application/octet-stream") for p in shard_paths]
    items.append((index_out.name, index_out, "application/json; charset=utf-8"))
    code = upload_to_r2(repo_root, args.bucket, items)
    if code != 0:
        return code
    print("R2 sharded audio bundle and index upload completed.")
    return delete_legacy_v1(repo_root, args.bucket) if args.delete_legacy else 0


if __name__ == "__main__":
    raise SystemExit(main())
