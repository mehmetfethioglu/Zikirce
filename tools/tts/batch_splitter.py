"""Silence-based PCM batch splitter with adaptive noise floor and diagnostics."""

from __future__ import annotations

from array import array
import math

from tts.audio_postprocess import check_pcm_not_silent, validate_clip_duration

_WORD_GAP_CANDIDATES: tuple[float, ...] = (0.95, 0.80, 0.65, 0.52, 0.42, 0.34, 0.26)
_MEANING_GAP_CANDIDATES: tuple[float, ...] = (1.20, 1.00, 0.85, 0.72, 0.60, 0.48, 0.38)


def _frame_rms_list(samples: array, frame_samples: int) -> list[float]:
    rms_list: list[float] = []
    for offset in range(0, len(samples), frame_samples):
        chunk = samples[offset : offset + frame_samples]
        if not chunk:
            break
        rms_list.append(math.sqrt(sum(s * s for s in chunk) / float(len(chunk))))
    return rms_list


def _merge_voiced_spans(
    voiced: list[bool],
    min_gap_frames: int,
    min_speech_frames: int,
) -> list[tuple[int, int]]:
    raw_spans: list[tuple[int, int]] = []
    start: int | None = None
    for idx, is_voiced in enumerate(voiced):
        if is_voiced and start is None:
            start = idx
        elif not is_voiced and start is not None:
            raw_spans.append((start, idx))
            start = None
    if start is not None:
        raw_spans.append((start, len(voiced)))
    if not raw_spans:
        return []

    merged: list[list[int]] = [[raw_spans[0][0], raw_spans[0][1]]]
    for s, e in raw_spans[1:]:
        if s - merged[-1][1] < min_gap_frames:
            merged[-1][1] = e
        else:
            merged.append([s, e])
    return [(s, e) for s, e in merged if (e - s) >= min_speech_frames]


def _spans_to_byte_offsets(
    spans: list[tuple[int, int]],
    total_samples: int,
    frame_samples: int,
    pad_samples: int,
) -> list[tuple[int, int]]:
    sample_spans: list[tuple[int, int]] = [
        (max(0, s_f * frame_samples - pad_samples), min(total_samples, e_f * frame_samples + pad_samples))
        for s_f, e_f in spans
    ]
    for idx in range(len(sample_spans) - 1):
        cur_s, cur_e = sample_spans[idx]
        nxt_s, nxt_e = sample_spans[idx + 1]
        if cur_e > nxt_s:
            mid = (cur_e + nxt_s) // 2
            sample_spans[idx] = (cur_s, mid)
            sample_spans[idx + 1] = (mid, nxt_e)
    return [(s * 2, e * 2) for s, e in sample_spans if e > s]


def _trim_chunk_edges(
    pcm_bytes: bytes,
    rms_th: float,
    sample_rate: int = 24000,
    frame_ms: int = 20,
    pad_sec: float = 0.025,
) -> bytes:
    """Trim leading and trailing silence/hiss from a single PCM slice down to pad_sec."""
    usable = len(pcm_bytes) - (len(pcm_bytes) % 2)
    if usable <= 0:
        return pcm_bytes
    samples = array("h")
    samples.frombytes(pcm_bytes[:usable])
    frame_samples = max(1, int(sample_rate * frame_ms / 1000))
    rms_list = _frame_rms_list(samples, frame_samples)
    if not rms_list:
        return pcm_bytes
    trim_th = max(rms_th, max(rms_list) * 0.05)
    voiced_idx = [i for i, r in enumerate(rms_list) if r >= trim_th]
    if not voiced_idx:
        return pcm_bytes
    pad_samples = int(pad_sec * sample_rate)
    start_s = max(0, voiced_idx[0] * frame_samples - pad_samples)
    end_s = min(len(samples), (voiced_idx[-1] + 1) * frame_samples + pad_samples)
    return pcm_bytes[start_s * 2 : end_s * 2] if end_s > start_s else pcm_bytes


def detect_speech_segments(
    pcm_bytes: bytes,
    sample_rate: int = 24000,
    frame_ms: int = 20,
    silence_rms: float = 220.0,
    min_gap_sec: float = 0.85,
    min_speech_sec: float = 0.18,
    pad_sec: float = 0.025,
) -> list[tuple[int, int]]:
    """Detect byte-offset (start, end) speech spans in 16-bit mono PCM audio."""
    usable = len(pcm_bytes) - (len(pcm_bytes) % 2)
    if usable <= 0:
        return []
    samples = array("h")
    samples.frombytes(pcm_bytes[:usable])
    frame_samples = max(1, int(sample_rate * frame_ms / 1000))
    rms_list = _frame_rms_list(samples, frame_samples)
    voiced = [r >= silence_rms for r in rms_list]
    spans = _merge_voiced_spans(
        voiced,
        max(1, int(round(min_gap_sec * 1000.0 / frame_ms))),
        max(1, int(round(min_speech_sec * 1000.0 / frame_ms))),
    )
    if not spans:
        return []
    return _spans_to_byte_offsets(spans, len(samples), frame_samples, int(pad_sec * sample_rate))


def split_batch_pcm_with_diag(
    pcm_bytes: bytes,
    expected_texts: list[str],
    kind: str,
    sample_rate: int = 24000,
) -> tuple[list[bytes] | None, str]:
    """Split batch PCM with adaptive noise-floor thresholds and return (chunks_or_None, diag)."""
    if not expected_texts:
        return [], "OK (0/0)"
    usable = len(pcm_bytes) - (len(pcm_bytes) % 2)
    if usable <= 0:
        return None, "uyumsuz (boş PCM)"

    samples = array("h")
    samples.frombytes(pcm_bytes[:usable])
    frame_ms = 20
    frame_samples = max(1, int(sample_rate * frame_ms / 1000))
    rms_list = _frame_rms_list(samples, frame_samples)
    sorted_rms = sorted(rms_list)
    noise_floor = sorted_rms[min(len(sorted_rms) - 1, int(len(sorted_rms) * 0.15))] if sorted_rms else 0.0

    adaptive_th = max(140.0, noise_floor * 2.5)
    rms_candidates: list[float] = []
    for th in (adaptive_th, 220.0, 350.0, 500.0):
        if all(abs(th - prev) >= 15.0 for prev in rms_candidates):
            rms_candidates.append(th)

    gaps = _WORD_GAP_CANDIDATES if kind == "word" else _MEANING_GAP_CANDIDATES
    bytes_per_sec = float(sample_rate * 2)
    pad_samples = int(0.025 * sample_rate)
    min_speech_frames = max(1, int(round(0.18 * 1000.0 / frame_ms)))

    best_n, best_rms, best_gap = 0, rms_candidates[0], gaps[0]
    for rms_th in rms_candidates:
        voiced = [r >= rms_th for r in rms_list]
        for gap in gaps:
            spans = _merge_voiced_spans(voiced, max(1, int(round(gap * 1000.0 / frame_ms))), min_speech_frames)
            if abs(len(spans) - len(expected_texts)) < abs(best_n - len(expected_texts)) or (best_n == 0 and spans):
                best_n, best_rms, best_gap = len(spans), rms_th, gap
            if len(spans) != len(expected_texts):
                continue
            byte_spans = _spans_to_byte_offsets(spans, len(samples), frame_samples, pad_samples)
            chunks = [_trim_chunk_edges(pcm_bytes[s:e], rms_th, sample_rate=sample_rate) for s, e in byte_spans]
            if len(chunks) == len(expected_texts) and all(
                check_pcm_not_silent(c) and validate_clip_duration(len(c) / bytes_per_sec, kind, t) is None
                for c, t in zip(chunks, expected_texts)
            ):
                return chunks, f"OK (rms={rms_th:.0f}, gap={gap:.2f}s, {len(chunks)}/{len(expected_texts)})"

    return None, f"uyumsuz (beklenen={len(expected_texts)}, en_yakin={best_n} @ rms={best_rms:.0f}, gap={best_gap:.2f}s)"


def split_batch_pcm(
    pcm_bytes: bytes,
    expected_texts: list[str],
    kind: str,
    sample_rate: int = 24000,
) -> list[bytes] | None:
    """Split batch PCM into exact expected_texts count or return None if misaligned."""
    chunks, _ = split_batch_pcm_with_diag(pcm_bytes, expected_texts, kind=kind, sample_rate=sample_rate)
    return chunks
