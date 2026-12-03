"""Unit tests for Cühela TTS voice audition and hardest-word pilot tools."""

from __future__ import annotations

import base64
import gzip
import json
import math
import os
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools"))

import generate_corpus_audio  # noqa: E402
from generate_corpus_audio import FatalApiError, run_batch  # noqa: E402
from tts.audio_postprocess import (  # noqa: E402
    check_pcm_not_silent,
    encode_m4a,
    pcm_to_wav,
    validate_clip_duration,
)
from tts.audition_html import write_audition_html  # noqa: E402
from tts.batch_splitter import detect_speech_segments, split_batch_pcm, split_batch_pcm_with_diag  # noqa: E402
from tts.corpus_catalog import load_corpus_words  # noqa: E402
from tts.cuhela_tts_config import (  # noqa: E402
    AUDITION_VOICES,
    HARDEST_WORDS,
    build_audition_prompt,
    build_word_prompt,
    compute_max_output_tokens,
    load_pronunciation_overrides,
    sanitize_meaning_for_tts,
)
from tts.cloud_gemini_tts_client import (  # noqa: E402
    CloudGeminiTtsClient,
    _split_style_and_text,
    _strip_wav_header_if_present,
)
from tts.gemini_tts_client import GeminiTtsClient, _is_transient_error  # noqa: E402


def _make_sine_pcm(duration_sec: float = 0.5, sample_rate: int = 24000) -> bytes:
    total = int(duration_sec * sample_rate)
    samples = [int(8000 * math.sin(2.0 * math.pi * 440.0 * i / sample_rate)) for i in range(total)]
    return struct.pack(f"<{total}h", *samples)


def _make_silence_pcm(duration_sec: float, sample_rate: int = 24000) -> bytes:
    return b"\x00\x00" * int(duration_sec * sample_rate)


class CuhelaTtsTests(unittest.TestCase):
    def test_sanitize_meaning_for_tts(self) -> None:
        self.assertEqual(
            sanitize_meaning_for_tts("(Gıda. dan) Gıdalanmak, beslenmek"),
            "Gıdalanmak, beslenmek",
        )
        self.assertEqual(
            sanitize_meaning_for_tts('(Hâlet. C.) Haller • “Suretler” vb.'),
            "Haller, Suretler ve benzeri",
        )

    def test_all_hardest_words_exist_in_corpus(self) -> None:
        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        with gzip.open(corpus_path, "rt", encoding="utf-8") as fh:
            corpus = json.load(fh)
        corpus_keys = {w[0] for q in corpus["quotes"] for w in q["w"]}
        self.assertEqual(len(HARDEST_WORDS), 15)
        for sample in HARDEST_WORDS:
            self.assertIn(sample.key, corpus_keys, f"Corpus key missing: {sample.key}")

    def test_prompt_builders_and_voice_count(self) -> None:
        self.assertEqual(len(AUDITION_VOICES), 6)
        self.assertIn("Zülcelâl", build_audition_prompt())
        self.assertIn("Gıdalanmak, beslenmek.", build_word_prompt(HARDEST_WORDS[-1]))
        self.assertNotIn("Gıdalanmak", build_word_prompt(HARDEST_WORDS[-1], include_meaning=False))

    def test_pcm_to_wav_and_ffmpeg_m4a(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            wav_path = tmp_dir / "tone.wav"
            m4a_path = tmp_dir / "tone.m4a"
            dur = pcm_to_wav(_make_sine_pcm(), wav_path)
            self.assertAlmostEqual(dur, 0.5, places=2)
            artifact = encode_m4a(wav_path, m4a_path, bitrate="48k")
            self.assertTrue(artifact.m4a_path.exists())
            self.assertGreater(artifact.m4a_bytes, 1000)

    def test_write_audition_html(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            html_path = write_audition_html(
                out_dir,
                audition_items=[{
                    "voice": "Enceladus",
                    "gender": "Erkek",
                    "timbre_tr": "Nefesli & Samimi",
                    "fit_note_tr": "Sıcak anlatım",
                    "wav_rel": "audition/enceladus.wav",
                    "m4a_rel": "audition/enceladus.m4a",
                    "duration_sec": 12.3,
                    "m4a_bytes": 48000,
                }],
                word_items=[{
                    "display": "Zülcelâl",
                    "category_tr": "İnceltme (lâ)",
                    "clean_meaning": "Sonsuz haşmet sahibi",
                    "voice": "Enceladus",
                    "wav_rel": "hardest/01.wav",
                    "m4a_rel": "hardest/01.m4a",
                    "duration_sec": 3.1,
                    "m4a_bytes": 16000,
                }],
                model="gemini-2.5-flash-preview-tts",
            )
            content = html_path.read_text(encoding="utf-8")
            self.assertIn("Enceladus", content)
            self.assertIn("Zülcelâl", content)

    def test_client_requires_api_key(self) -> None:
        clean_env = {k: v for k, v in os.environ.items() if k not in ("GEMINI_API_KEY", "GOOGLE_API_KEY")}
        with mock.patch.dict(os.environ, clean_env, clear=True):
            with self.assertRaises(RuntimeError) as ctx:
                GeminiTtsClient()
            self.assertIn("GEMINI_API_KEY", str(ctx.exception))

    def test_corpus_catalog_has_zero_collisions_and_empty_meanings(self) -> None:
        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        overrides = load_pronunciation_overrides()
        entries = load_corpus_words(corpus_path, overrides=overrides)
        self.assertEqual(len(entries), 2906)
        self.assertEqual(len({e.audio_id for e in entries}), 2906)
        self.assertEqual([e.key for e in entries if not e.tts_meaning.strip()], [])
        telakki = next(e for e in entries if e.key == "TELAKKİ")
        self.assertEqual(telakki.tts_word, "Telâk-kî")

    def test_sanitizer_handles_ellipsis_and_abbreviations(self) -> None:
        self.assertEqual(
            sanitize_meaning_for_tts("Hile, dolap vs. 8 kg Hz. Yusuf"),
            "Hile, dolap vesaire 8 kilogram Hazreti Yusuf",
        )
        self.assertEqual(
            sanitize_meaning_for_tts("Birinci cümle. Yarım kalan kısım..."),
            "Birinci cümle.",
        )

    def test_silence_and_duration_guards(self) -> None:
        self.assertFalse(check_pcm_not_silent(b"\x00\x00" * 1000))
        self.assertTrue(check_pcm_not_silent(_make_sine_pcm(0.5)))
        self.assertIsNotNone(validate_clip_duration(0.1, "word", "Zülcelâl"))
        self.assertIsNotNone(validate_clip_duration(90.0, "word", "Zülcelâl"))
        self.assertIsNone(validate_clip_duration(1.1, "word", "Zülcelâl"))
        self.assertIsNone(validate_clip_duration(3.5, "meaning", "Kısa bir anlam"))

    def test_run_batch_creates_separate_word_and_meaning_clips(self) -> None:
        class FakeSynth:
            def synthesize_pcm(self, prompt: str, voice_name: str) -> bytes:
                return _make_sine_pcm(1.0)

        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        entries = load_corpus_words(corpus_path, overrides=load_pronunciation_overrides())[:3]
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            manifest = run_batch(entries, FakeSynth(), out_dir, voice="Charon", bitrate="32k", workers=2)
            self.assertEqual(manifest["wordCount"], 3)
            self.assertEqual(manifest["failedClipCount"], 0)
            for item in manifest["entries"]:
                self.assertTrue((out_dir / item["word_rel"]).exists())
                self.assertTrue((out_dir / item["meaning_rel"]).exists())
            self.assertEqual(list(out_dir.rglob("*.wav")), [])
            self.assertTrue((out_dir / "audio_manifest.json").exists())
            self.assertTrue((out_dir / "preview.html").exists())

    def test_split_batch_pcm_exact_5_words(self) -> None:
        sil = _make_silence_pcm(1.2)
        word = _make_sine_pcm(0.8)
        batch_pcm = sil + (word + sil) * 5
        chunks = split_batch_pcm(batch_pcm, ["Abes", "Acîb", "Âciz", "Adâvet", "Adedince"], kind="word")
        self.assertIsNotNone(chunks)
        self.assertEqual(len(chunks or []), 5)

    def test_split_batch_pcm_ignores_short_internal_meaning_pause(self) -> None:
        gap = _make_silence_pcm(1.4)
        burst_a = _make_sine_pcm(1.1)
        burst_with_internal_pause = _make_sine_pcm(0.9) + _make_silence_pcm(0.35) + _make_sine_pcm(0.9)
        batch_pcm = gap + burst_a + gap + burst_with_internal_pause + gap + burst_a + gap + burst_a + gap
        texts = ["Birinci anlam", "İkinci uzun anlam", "Üçüncü anlam", "Dördüncü anlam"]
        self.assertEqual(len(detect_speech_segments(batch_pcm, min_gap_sec=1.15)), 4)
        chunks = split_batch_pcm(batch_pcm, texts, kind="meaning")
        self.assertIsNotNone(chunks)
        self.assertEqual(len(chunks or []), 4)

    def test_split_batch_pcm_returns_none_on_mismatch(self) -> None:
        sil = _make_silence_pcm(1.2)
        batch_pcm = sil + (_make_sine_pcm(0.7) + sil) * 3
        self.assertIsNone(split_batch_pcm(batch_pcm, ["A", "B", "C", "D", "E"], kind="word"))

    def test_run_batch_in_batch_split_mode_without_bisection(self) -> None:
        sil = _make_silence_pcm(1.35)
        batch_pcm = sil + (_make_sine_pcm(0.9) + sil) * 3

        class FakeBatchSynth:
            def synthesize_pcm(self, prompt: str, voice_name: str) -> bytes:
                return batch_pcm

        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        entries = load_corpus_words(corpus_path, overrides=load_pronunciation_overrides())[:3]
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            manifest = run_batch(entries, FakeBatchSynth(), out_dir, voice="Charon", bitrate="32k")
            self.assertEqual(manifest["wordCount"], 3)
            self.assertEqual(manifest["failedClipCount"], 0)
            self.assertEqual(manifest["bisections"], 0)

    def test_split_batch_pcm_with_diag_handles_elevated_noise_floor(self) -> None:
        total_hum = int(1.2 * 24000)
        hum = struct.pack(f"<{total_hum}h", *[280 if i % 2 == 0 else -280 for i in range(total_hum)])
        batch_pcm = hum + (_make_sine_pcm(0.8) + hum) * 4
        chunks, diag = split_batch_pcm_with_diag(batch_pcm, ["A", "B", "C", "D"], kind="word")
        self.assertIsNotNone(chunks)
        self.assertEqual(len(chunks or []), 4)
        self.assertTrue(diag.startswith("OK ("))

    def test_fatal_api_error_fails_fast_without_bisection(self) -> None:
        class FakeFatalSynth:
            def __init__(self) -> None:
                self.calls = 0

            def synthesize_pcm(self, prompt: str, voice_name: str) -> bytes:
                self.calls += 1
                raise RuntimeError("401 API_KEY_INVALID")

        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        entries = load_corpus_words(corpus_path, overrides=load_pronunciation_overrides())[:5]
        synth = FakeFatalSynth()
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(FatalApiError):
                run_batch(entries, synth, Path(tmp), voice="Charon", bitrate="32k")
        self.assertEqual(synth.calls, 1)

    def test_probe_dry_run_exits_zero(self) -> None:
        code = generate_corpus_audio.main(["--pack", "rn_sozler", "--probe", "--dry-run"])
        self.assertEqual(code, 0)

    def test_single_clip_trims_trailing_silence_on_attempt_1(self) -> None:
        raw_padded = _make_sine_pcm(1.0) + _make_silence_pcm(4.0)

        class FakePaddedSynth:
            def __init__(self) -> None:
                self.calls = 0

            def synthesize_pcm(self, prompt: str, voice_name: str) -> bytes:
                self.calls += 1
                return raw_padded

        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        entries = load_corpus_words(corpus_path, overrides=load_pronunciation_overrides())[:1]
        synth = FakePaddedSynth()
        with tempfile.TemporaryDirectory() as tmp:
            manifest = run_batch(
                entries, synth, Path(tmp), voice="Charon", bitrate="32k",
                word_batch_size=1, meaning_batch_size=1,
            )
            self.assertEqual(manifest["wordCount"], 1)
            self.assertEqual(manifest["failedClipCount"], 0)
        self.assertEqual(synth.calls, 2)

    def test_is_transient_error_skips_daily_quota_and_retries_inline_data(self) -> None:
        self.assertFalse(_is_transient_error(RuntimeError("429 GenerateRequestsPerDayPerProjectPerModel")))
        self.assertTrue(_is_transient_error(RuntimeError("429 RESOURCE_EXHAUSTED RPM")))
        self.assertTrue(_is_transient_error(RuntimeError("The read operation timed out")))
        self.assertTrue(_is_transient_error(RuntimeError("ses verisi (inline_data) bulunamadı")))

    def test_compute_max_output_tokens_caps_word_and_meaning_batches(self) -> None:
        word_cap = compute_max_output_tokens([f"Kelime{i}" for i in range(12)], "word")
        self.assertLess(word_cap, 1000)
        mean_cap = compute_max_output_tokens(["Kısa anlam açıklaması"] * 10, "meaning")
        self.assertGreaterEqual(mean_cap, 400)
        self.assertLessEqual(mean_cap, 2400)

    def test_budget_exceeded_error_stops_and_saves_manifest(self) -> None:
        class FakeCostlySynth:
            def __init__(self) -> None:
                self.calls = 0

            def synthesize_pcm(self, prompt: str, voice_name: str, max_output_tokens: int | None = None) -> bytes:
                self.calls += 1
                # 40s PCM = $0.01 per call
                return _make_sine_pcm(1.0) + _make_silence_pcm(39.0)

        corpus_path = REPO_ROOT / "assets" / "data" / "risale_corpus.json.gz"
        entries = load_corpus_words(corpus_path, overrides=load_pronunciation_overrides())[:5]
        synth = FakeCostlySynth()
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            manifest = run_batch(
                entries, synth, out_dir, voice="Charon", bitrate="32k",
                word_batch_size=1, meaning_batch_size=1, max_usd=0.015,
            )
            self.assertTrue(manifest["budgetStopped"])
            self.assertTrue((out_dir / "audio_manifest.json").exists())
            self.assertEqual(synth.calls, 2)

    def test_split_batch_pcm_with_short_045s_pauses(self) -> None:
        gap = _make_silence_pcm(0.45)
        batch_pcm = gap + (_make_sine_pcm(0.7) + gap) * 5
        chunks = split_batch_pcm(batch_pcm, ["A", "B", "C", "D", "E"], kind="word")
        self.assertIsNotNone(chunks)
        self.assertEqual(len(chunks or []), 5)

    def test_cloud_split_style_and_text(self) -> None:
        style, body = _split_style_and_text("Yönerge başlığı:\n\nZülcelâl.")
        self.assertEqual(style, "Yönerge başlığı")
        self.assertEqual(body, "Zülcelâl.")
        no_style, plain = _split_style_and_text("Yalnızca metin.")
        self.assertIsNone(no_style)
        self.assertEqual(plain, "Yalnızca metin.")

    def test_cloud_strip_wav_header_preserves_pcm(self) -> None:
        pcm = _make_sine_pcm(0.25)
        with tempfile.TemporaryDirectory() as tmp:
            wav_path = Path(tmp) / "sample.wav"
            pcm_to_wav(pcm, wav_path)
            wav_bytes = wav_path.read_bytes()
        self.assertTrue(wav_bytes.startswith(b"RIFF"))
        self.assertEqual(_strip_wav_header_if_present(wav_bytes), pcm)
        self.assertEqual(_strip_wav_header_if_present(pcm), pcm)

    def test_cloud_gemini_tts_client_args_and_transient_retry(self) -> None:
        pcm = _make_sine_pcm(0.25)
        with tempfile.TemporaryDirectory() as tmp:
            wav_path = Path(tmp) / "resp.wav"
            pcm_to_wav(pcm, wav_path)
            wav_bytes = wav_path.read_bytes()

        calls: list[dict[str, object]] = []

        class FakeResponse:
            def __init__(self, status_code: int, body: dict[str, object] | None = None, text: str = "") -> None:
                self.status_code = status_code
                self._body = body or {}
                self.text = text

            def json(self) -> dict[str, object]:
                return self._body

        class FakeSession:
            def __init__(self) -> None:
                self.attempts = 0

            def post(self, url: str, headers: dict[str, str], json: dict[str, object], timeout: float) -> FakeResponse:
                self.attempts += 1
                calls.append({"url": url, "headers": headers, "json": json, "timeout": timeout})
                if self.attempts == 1:
                    return FakeResponse(429, text="RESOURCE_EXHAUSTED")
                return FakeResponse(200, body={"audioContent": base64.b64encode(wav_bytes).decode("ascii")})

        class FakeCreds:
            valid = True
            token = "fake-token"

            def refresh(self, request: object) -> None:
                del request

        with mock.patch("time.sleep") as sleep_mock:
            client = CloudGeminiTtsClient(
                project_id="cuhela",
                model="gemini-2.5-flash-tts",
                session=FakeSession(),
                credentials=FakeCreds(),
            )
            out_pcm = client.synthesize_pcm("Sakin oku:\n\nZülcelâl.", voice_name="Charon")

        self.assertEqual(out_pcm, pcm)
        self.assertEqual(len(calls), 2)
        sleep_mock.assert_called_once()
        self.assertEqual(calls[0]["headers"]["x-goog-user-project"], "cuhela")
        self.assertEqual(calls[0]["json"]["input"], {"text": "Zülcelâl.", "prompt": "Sakin oku"})
        self.assertEqual(
            calls[0]["json"]["voice"],
            {"languageCode": "tr-TR", "name": "Charon", "modelName": "gemini-2.5-flash-tts"},
        )


if __name__ == "__main__":
    unittest.main()
