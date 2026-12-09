# Spec — whisper.cpp word-timestamps + decoding knobs in the transcription job surface (spec only, no PR)

- **Date:** 8 Dec 2026
- **Status:** SPEC ONLY — no code built, no PR placed.
- **Source:** whisper.cpp REA pass 2, `track7-whisper-cpp.md` F8/F12/F13,
  Audio D1 evidence table.
- **Tagger base verified against:** main `5368f2e2` (8 Dec 2026; PR #202 merged).

## Gating decision (Glenn's call — this spec does not decide it)

**Audio D1 (still open): stay on the FFmpegKit `whisper` filter +
FP32 base.en vs migrate to whisper.cpp Q5_1** (+ Pack 6 front-end +
abort + single worker queue). Everything in this spec is the
*migrate* side's control surface. Building it before D1 is decided
would add options the only engine in the app cannot honour — dead
surface. The stay side cannot claim the size win either (whether the
FFmpegKit filter accepts Q5_1 is unverified — track7 gap G6).

## What is already on main (verified live)

- `lib/core/speech_to_text.dart` — transcription via the FFmpegKit
  `whisper` filter. The filter chain builder takes `modelPath`,
  `language`, `srtPath` only. **Language pinning already exists:**
  `transcribe(wavPath, {language = 'en'})`, default `'en'`, no
  auto-detect. That is the one decoding knob the current engine
  exposes, and it already matches whisper.cpp's `language = "en"` +
  `detect_language = false` default.
- `lib/core/transcription_job.dart` — `TranscriptionJob`
  (progress / cancel / complete / error), the Tagger-side shape of
  whisper.cpp's three job primitives (`whisper_progress_callback`,
  `whisper_new_segment_callback`, `abort_callback`).
  `lib/core/srt_format.dart` + `lib/core/lrc.dart` — segment-level
  subtitle writers (SRT/LRC), the shape of the CLI's output writers.
- `lib/core/whisper_model.dart` — model download + SHA-256 guard
  (`WhisperModel.isReady()`, `ModelDigest.matches`, `.part`
  downloads). Pinned file `ggml-base.en.bin`, 147,964,211 B.
- Attribution: `LICENSES.md` §4.2 + row 42 (whisper.cpp + vendored
  ggml, MIT, © 2023-2026 The ggml authors; design lineage for the job
  primitives + subtitle writers). No new attribution is owed by
  exposing the params (fresh Dart from the API spec; no whisper.cpp
  source copied). **The model weights are a separate question:**
  the ggml files are conversions of OpenAI's Whisper weights; no
  weight licence is shipped by the repo.

## Knobs to expose (whisper.cpp `whisper_full_params`, verified at head `140136e`)

From `include/whisper.h` + `src/whisper.cpp:6097+` defaults
(`track7-whisper-cpp.md` F12):

| Knob | whisper.cpp default | Tagger surface |
|---|---|---|
| Language pinning | `language = "en"`, `detect_language = false` | **Already exists** (`speech_to_text.dart`, `language = 'en'`). No work. |
| Temperature fallback | `temperature = 0.0`, `temperature_inc = 0.2`, ladder 0.0→1.0 on high entropy / low logprob / no-speech (`entropy_thold = 2.4`, `logprob_thold = -1.0`, `no_speech_thold = 0.6`) | New: `temperature`, `temperatureInc` on the job options. Defaults = whisper.cpp defaults. |
| Token timestamps | `token_timestamps` + `thold_pt` / `thold_ptsum`; per-token data via `whisper_full_get_token_data` | New: `wordTimestamps: bool` on the job options; per-token `t0`/`t1` surfaced as word-level segments. CLI `-owts` is the reference output. |
| Word-level output | CLI `--output-words` (`-owts`) | New: `.lrc`-style word export is out of scope; the need is *lyrics text into tags* with word times available to the Forge UI, not subtitle files. |
| Strategy | greedy, `best_of = 5`; beam search available (`beam_size = 5`); `suppress_blank = true`; `no_context = true` | New (optional): `beamSize` (0 = greedy). Default greedy, matching the repo default and the Android JNI example's hardcode. |
| Initial prompt | `initial_prompt` / `prompt_tokens` + `carry_initial_prompt` | **Do NOT expose in v1.** Seeding the decoder with Sentinel-normalised artist/title is a design question the repo does not answer (track7 F12) — spec it separately, Glenn's call. |
| Grammar | `grammar_rules` / `grammar_penalty` | **Do NOT expose.** No example applies it to lyrics. |
| Tinydiarize | `tdrz_enable`, needs the `small.en-tdrz` model | **Do NOT expose.** Marks `[SPEAKER_TURN]`; irrelevant for solo-vocal lyrics, needs a different model file. |
| VAD | `params.vad` + `vad_model_path` (Silero, separate small model file) | Separate item (Pack 6 front-end). Silero weights' licence was **not** verified (track7 pitfall 10) — check before shipping the model file. Do not conflate with these knobs. |

## Design (to build once D1 goes "migrate")

1. **`TranscriptionOptions` value object** (new, next to
   `TranscriptionJob` in `lib/core/transcription_job.dart`, or in
   `speech_to_text.dart` — builder's call):
   `language` (default `'en'`), `temperature` (default `0.0`),
   `temperatureInc` (default `0.2`), `wordTimestamps` (default
   `false`), `beamSize` (default `0` = greedy). All optional with
   whisper.cpp defaults, so existing callers are unaffected.
2. **Plumbing:** `SpeechToText.transcribe` / `WhisperFfmpegEngine`
   accept the options; the *migrated* native layer (JNI/Kotlin,
   per `track7` F6 — single-thread executor, `whisper_init_*_with_params`
   everywhere, error propagation, never the example's hardcoded
   `"en"`/greedy/no-callbacks/silent-failure `fullTranscribe`)
   maps each option onto `whisper_full_params`. The FFmpegKit engine
   keeps accepting `language` only and documents the rest as
   unsupported-on-that-engine — no silent no-ops.
3. **Word timestamps surface:** when `wordTimestamps` is on, the job
   delivers word-level segments (`text`, `t0`, `t1` in centiseconds,
   same units as the segment accessors) alongside the full text, so
   the Forge can show word-synced lyrics. The existing SRT/LRC
   writers gain a word-level variant only if a consumer needs it —
   do not build writers speculatively.
4. **Progress honesty:** `whisper_progress_callback` fires ~once per
   30 s encoder window (~6 updates for a 3-minute track — track7
   pitfall 6). The job's progress bar must combine it with
   `new_segment_callback` + elapsed-time interpolation, and say so in
   the UI — never present the coarse callback as fine-grained progress.
5. **Threading:** `n_threads = 2` on the Moto G (high-perf-core
   count — track7 F10, `WhisperCpuConfig` frequency-binning, MIT
   reusable). Never take the library default of 4 (oversubscribes
   the 2 perf cores). `whisper_full_parallel` is NOT the default
   (boundary quality loss + callbacks disabled on workers — F9).

## Measurements that must precede the build (D1 evidence, not opinions)

From track7 "What would settle D1": (1) `whisper-bench` base.en vs
base.en-q5_1 at `-t 2` on the Moto G (latency + peak RSS); (2) WER
comparison on a fixed Tagger audio set (speech + sung lyrics +
music-backed vocals) for F16 base.en vs Q5_1; (3) probe whether the
FFmpegKit filter loads `ggml-base.en-q5_1.bin` at all; (4) Silero
VAD pass/fail on the same set. **No decision is offered here.**
Additional gates from the track: resolve the pinned-file SHA
discrepancy first (upstream base.en SHA `137c4040…` vs Tagger's
recorded prefix `a03779c8…`; the file is F16 by size/`ftype`, not
FP32 — track7 F2/pitfall 1); pin whisper.cpp at v1.9.6 or commit
`140136e`, never floating master (pitfall 8); pin Tagger's own
SHA-256 for the Q5_1 file (upstream publishes none — F1/F2); keep
the ggml model store separate from `.Sovereign_GGUFs` (different
format, different verification — F14).

## What it needs to proceed

- **Glenn's decision D1** (stay vs migrate) — the gate for all of it.
- **Moto G measurements** (1)–(4) above, in that order — the build
  PR should cite measured numbers, not repo claims (the repo
  publishes no WER, no Q5_1 memory figure, and no Dimensity 6300
  numbers anywhere).
- **Laptop/CI:** the JNI + native build (NDK, 16 KB page-size `.so`
  alignment, targetSdk 36) is a laptop/CI gate; the Dart options
  surface is VM-buildable and CI-verifiable once the native side exists.

## Non-goals / do-not-copy

- Do NOT copy `stream.cpp` as a component (self-declared PoC on SDL2
  mic capture — port the callback pattern, not the file).
- Do NOT copy `vad_simple` (energy-drop trigger fires on musical
  dynamics, not vocal boundaries).
- Do NOT copy the JNI example verbatim (hardcoded `"en"`, greedy, no
  callbacks, silent failure, deprecated `whisper_init` on one path,
  `finalize()` + `runBlocking`).
- Do NOT use `whisper_full_parallel` as the default.
- Do NOT assume Q5_1 is "verified" because it is downloadable
  (no SHA, no WER, no memory figure upstream).
- Do NOT ship the Silero VAD model without checking its licence.
- Do NOT conflate ggml and GGUF stores.
