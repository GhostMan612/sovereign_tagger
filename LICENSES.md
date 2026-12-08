# LICENSES & INTELLECTUAL PROPERTY GOVERNANCE

> **Project:** Sovereign Tagger (`com.sovereigntagger`)  
> **Primary License:** GNU General Public License v3.0 (GPL-3.0-or-later)  
> **Target Distribution:** F-Droid, IzzyOnDroid, Self-Hosted APK  
> **Effective Date:** November 2026

---

## 1. Executive Licensing Architecture

Sovereign Tagger is an autonomous, decentralized media workstation engineered for Android. It operates under the **GNU General Public License v3.0 (GPLv3)**.

### Why GPLv3 is Mandatory for Sovereign Tagger
Sovereign Tagger incorporates `ffmpeg_kit_extended_flutter` configured in its `pubspec.yaml` with:
```yaml
ffmpeg_kit_extended_config:
  type: "full"
  gpl: true
```
This flag links a complete FFmpeg build including GPL-licensed libraries (such as `libx264` and GPL-gated DSP filters). Under §5(c) and §6 of the GNU General Public License, any combined work linking GPL object code must be conveyed as a whole under the terms of the GPL. Sovereign Tagger embraces this copyleft protection to guarantee that every user retains full freedom to inspect, modify, run, and redistribute the application.

---

## 2. Component & Dependency License Inventory

The following table provides an exhaustive breakdown of every subsystem, runtime, library, and asset bundled into or referenced by Sovereign Tagger:

| Component / Subsystem | Source / Upstream | Stated License | Compatibility with GPLv3 |
|---|---|---|---|
| **Sovereign Tagger Source** (`lib/`, `shaders/`) | Sovereign Mantle Core | **GPL-3.0-or-later** | Native |
| **FFmpeg Extended Kit** (`ffmpeg_kit_extended_flutter: ^0.6.2`) | FFmpeg / FFmpegKit Extended | **GPL-3.0** (`full` + `gpl: true`) | Identical |
| **Chaquopy Python SDK** (`gradle:17.0.0`) | Chaquo Ltd. | **Chaquopy Open-Source / Dual-License** | Free for non-commercial & open-source builds |
| **Seedvault backup backends** (`lib/core/vault_backend.dart` — `VaultBackend` interface + local-file backend + retry decorator, adapted from `core/.../backends/Backend.kt` and `RetryBackend.kt`; SAF / WebDAV / USB backends not built) | The Calyx Institute / seedvault-app/seedvault | **Apache License 2.0** | Compatible with GPLv3 (§7 notice) |
| **yt-dlp Subsystem** (`yt-dlp` in Python 3.14) | yt-dlp Team | **The Unlicense** (Public Domain) | Permissive / GPL-compatible |
| **Mutagen Audio Metadata** (`mutagen`) | Quod Libet Team | **GPL-2.0-or-later** | Compatible with GPLv3 |
| **LyricsGenius** (`lyricsgenius`) | John W. Miller | **MIT License** | Compatible with GPLv3 |
| **Beets matching algorithm (Dart port)** (`lib/services/ghost_matcher.dart` — weighted Distance accumulator, music-aware string distance, optimal track assignment, Recommendation tiers, no-match discipline) | beetbox/beets (Adrian Sampson, Copyright (c) 2010-2016), master `34723d8`, v2.15.0 | **MIT License** | Compatible with GPLv3 — MIT notice kept in full in the file header; see also `lib/services/ghost_matcher.dart` porting notes |
| **MusicBrainz Picard matching structure + cover-art queue + date-part extraction (fresh Dart re-implementation from the behavioral spec; no Picard source pasted)** (`lib/services/cover_art_queue.dart` — provider queue + image list, CAA thumbnail ladder, include/exclude type gate; `lib/core/sentinel_date.dart` — `$year()` / `$month()` / `$day()`; `lib/services/ghost_matcher.dart` — tri-state best-match decision, length score / mismatch penalty, same-title discriminator, PICARD-3527/3537 change confidence) | metabrainz/picard (MusicBrainz Picard Team), master `5bbe08a`, release 3.0.6 | **GPL-2.0-or-later** | Compatible with GPLv3 via the "or later" clause — behavior-level re-implementation, no copied source; see the per-file headers |
| **Cactus Compute Whistle Engine** (`libneedle.a`, `needle.h`, `whistle.cact`) | Cactus Compute | **Apache License 2.0** | Compatible with GPLv3 (§7 notice) |
| **llama.cpp — GGUF validation checklist, gguf-hash manifest shape, quantization policy** (`lib/core/gguf_integrity.dart`, re-implemented in Dart; no vendored code) | ggml-org / The ggml authors | **MIT License** | Compatible with GPLv3 (notice kept in §4.4) |
| **llamadart — GGUF fd-load status + GPU-memory-fit contract surface (vendored Dart-only excerpt)** (`third_party/llamadart/`, MIT notice in `third_party/llamadart/LICENSE` and §4.5) | leehack/llamadart (Jhin Lee), main `52574384`, v0.26.0 | **MIT License** | Compatible with GPLv3 (notice kept in full) |
| **native_exif — EXIF metadata read/write bridge (Dart + Kotlin port)** (`lib/core/native_exif.dart`, `android/app/src/main/kotlin/com/sovereigntagger/NativeExifBridge.kt` — direct port of `Exif` / `NativeExifPlugin`, channel renamed to `com.sovereign.tagger/native_exif`, intl dependency removed; iOS Swift NOT copied, Android-only; MIT notice in full in both file headers and §4.6) | cloudacy/native_exif (cloudacy OG, Copyright (c) 2021), HEAD `0d644b86`, v0.8.0 | **MIT License** | Compatible with GPLv3 (notice kept in full) |
| **whisper.cpp — async job primitives + subtitle writers (design lineage)** (`lib/core/transcription_job.dart`, `lib/core/srt_format.dart` — fresh Dart implementation from spec; no whisper.cpp source copied) | ggml-org / The ggml authors | **MIT License** | Compatible with GPLv3 (notice kept in §4.2) |
| **LiteRT Edge Inference Engine** (`com.google.ai.edge.litert:litert:1.4.0`) | Google AI Edge / TensorFlow Lite | **Apache License 2.0** | Compatible with GPLv3 |
| **SentencePiece Tokenizer** (`SentencePieceTokenizer.kt`) | Google / Sovereign Tagger Kotlin port | **Apache License 2.0** | Compatible with GPLv3 |
| **Seedvault backup patterns** (`lib/core/backup_status.dart` — per-store failure taxonomy + percent-sampled integrity verification, adapted from `Metadata.kt` `PackageState` and `repo/Checker.kt`) | The Calyx Institute / seedvault-app/seedvault | **Apache License 2.0** | Compatible with GPLv3 (§7 notice) |
| **Seedvault backup retention** (`lib/core/backup_retention.dart` — parameterized per-plane retention policy + backup-set registry + prune selection, adapted from `repo/Pruner.kt` and `storage/.../prune/RetentionManager.kt`; policy numbers are caller-supplied, none decided here) | The Calyx Institute / seedvault-app/seedvault | **Apache License 2.0** | Compatible with GPLv3 (§7 notice) |
| **Phonograph Plus staged tag-edit model** (`lib/core/forge_edit.dart` — four typed actions, validate-then-execute, NoChange short-circuit, one commit per file, staged diff preview + confirm, batch agree-or-blank, per-file results; fresh Dart implementation, no Phonograph Plus code pasted) | chr56 / Phonograph_Plus (Copyright (c) 2022~2025 chr_56), dev `fc84e5e` | **GPL-3.0** | Same licence as Tagger itself — no new licence obligation; attribution kept in the file header |
| **jaudiotagger Android Port** (`Id3Tagger.kt`) | Paul Taylor / jaudiotagger | **LGPL-2.1-or-later** | Compatible with GPLv3 |
| **Kid3 frame mapping + title case (Dart port)** (`lib/core/frame_map.dart` — 49-row unified cross-format frame table as data; `lib/core/title_case.dart` — direct port of `toTitleCase()` from `TitleCase.qml`; ID3v2 version preservation in `Id3Tagger.kt`, re-implemented against jaudiotagger, no Kid3 code) | KDE/kid3 (Urs Fleisch; toTitleCase: John Gruber / John Resig), master `4796d9c`, v3.10.2 | **GPL-2.0-or-later** (table + preservation rule — compatible with GPLv3 via "or later"); **MIT License** (toTitleCase only — notice kept in full in `lib/core/title_case.dart`) | Compatible with GPLv3 — see `lib/core/frame_map.dart` + `lib/core/title_case.dart` headers |
| **Aves EXIF orientation model (Dart adaptation)** (`lib/core/exif_orientation.dart` — EXIF code → `rotationDegrees`/`isFlipped` + render-time flip/`RotatedBox` transform; grid wiring in `lib/screens/photos_screen.dart`; no Aves thumbnail/catalogue/native code copied) | deckerst/aves (Thibault Deckers, Copyright (c) 2020), develop `a0a34d2c` | **BSD-3-Clause** | Compatible with GPLv3 — BSD-3 notice kept in full in the file header + `third_party/aves/LICENSE`; see also `third_party/README.md` |
| **just_audio & audio_service** | Ryan Heise | **MIT License** | Compatible with GPLv3 |
| **audio_session** | Ryan Heise | **MIT License** | Compatible with GPLv3 |
| **video_player** | Flutter Community / Google | **BSD-3-Clause** | Compatible with GPLv3 |
| **audio_waveforms** | Simform Solutions | **MIT License** | Compatible with GPLv3 |
| **file_picker** | Miguel Ruivo | **MIT License** | Compatible with GPLv3 |
| **permission_handler** | Baseflow | **MIT License** | Compatible with GPLv3 |
| **shared_preferences / path_provider** | Flutter Team | **BSD-3-Clause** | Compatible with GPLv3 |
| **flutter_colorpicker** | mchome | **MIT License** | Compatible with GPLv3 |
| **wakelock_plus** | CreativeCreatorORM | **BSD-3-Clause** | Compatible with GPLv3 |
| **ACRCloud Universal SDK** (`AcrCloudBridge.kt`) | ACRCloud | **Proprietary / Free Evaluation** | *See Section 3 for F-Droid isolation* |
| **Font: ShareTechMono** | Carrois Type Design | **SIL Open Font License 1.1** | Freely embeddable |
| **Font: VT323** | Peter Hull | **SIL Open Font License 1.1** | Freely embeddable |
| **Seedvault key derivation + BIP39 mnemonic** (`lib/core/vault_key_derivation.dart` — HKDF-SHA256 labelled subkeys + 64-byte seed split, adapted from `crypto/Crypto.kt`, `core/.../crypto/CoreCrypto.kt` and `crypto/KeyManager.kt`; `lib/core/bip39_mnemonic.dart` + `lib/core/bip39_wordlist.dart` — 12-word recovery code + seed derivation per BIP39, wordlist is MIT specification data) | The Calyx Institute / seedvault-app/seedvault; BIP39: bitcoin/bips (Marek Palatinus, Pavol Rusnak, Aaron Voisine, Sean Bowe) | **Apache License 2.0** (derivation / mnemonic construction); **MIT License** (BIP39 wordlist) | Compatible with GPLv3 (§7 notice) |

---

## 3. F-Droid & Free Software Distribution Matrix

### The F-Droid Policy
F-Droid has strict inclusion criteria:
1. All applications must be built 100% from source using the F-Droid build server.
2. No non-free binary blobs or proprietary tracking libraries may be present in the build tree.
3. Network calls to third-party proprietary services must be optional and user-configured.

### Distribution Paths for Sovereign Tagger

#### Option 1: IzzyOnDroid & Self-Hosted F-Droid Repository (Distribution Candidate)
- **Status:** **Not yet independently verified for publication.**
- **Mechanism:** Signed APK distribution via a self-hosted repository is a possible path. Third-party repository submission, provenance, license compatibility, signing, and acceptance requirements must be verified before describing the build as ready.
- **Payload:** Bundles the complete matrix: Chaquopy Python 3.14, prebuilt ARM64 `libneedle.a`, embedded `whistle.cact` model weights, and the ACRCloud Universal binary bridge.
- **User Experience:** Seamless updates via the official F-Droid client app with zero feature degradation.

#### Option 2: Official F-Droid Main Repository Build
To be accepted into the official F-Droid main repository (which compiles everything from source on GitLab CI without internet access during build), two constraints must be handled:
1. **ACRCloud SDK:** The proprietary ACRCloud `.aar` library cannot be compiled from source. In Sovereign Tagger, the ACRCloud integration is already completely decoupled behind `AcrCloudBridge.kt` and `MetadataSources.acrConfigured()`. When keys are not supplied, Sovereign Tagger gracefully falls back to local file-name heuristics, Genius, LRCLIB, and MusicBrainz. For a pure F-Droid main build, this bridge can be excluded via Gradle flavor.
2. **Chaquopy & Python Toolchain:** F-Droid build environments often restrict precompiled Python wheels. The repository already contains an architectural specification for a pure Dart/Kotlin SDK edition (`.blueprints/SDK-EDITION-SPEC.md`, Phase S0–S4) where YouTube/SoundCloud enrichment is performed via native HTTPS and FFmpeg, allowing full headless compilation in standard F-Droid builders.

---

## 4. Artificial Intelligence & Neural Model Weight Governance

Sovereign Tagger incorporates cutting-edge on-device neural edge computing. The licensing of model weights and runtime graphs is defined below:

### 1. Whistle Speech-to-Text Model (`assets/models/whistle.cact`)
- **Author:** Cactus Compute
- **Size:** 16,919,407 bytes (16.9 MB)
- **License:** Apache License 2.0
- **Distribution:** Embedded directly in application assets. Fully offline, no server communication.

### 2. Whisper Speech Recognition (`ggml-base.en.bin`)
- **Author:** OpenAI / Georgi Gerganov (whisper.cpp)
- **Size:** ~141 MB
- **License:** MIT License
- **Distribution:** On-demand download from Hugging Face or user-mounted. Not packaged inside the APK to preserve initial download footprint.
- **Design lineage (REA pass 2, C11):** the async job shape (`TranscriptionJob`: progress / cancel) follows the three primitives in whisper.cpp's C API (`whisper_progress_callback`, `whisper_new_segment_callback`, `abort_callback`), and the VTT/LRC writers follow the CLI's output writers — re-implemented in Dart from the spec; no whisper.cpp source is vendored, linked, or copied. whisper.cpp and its vendored ggml are both MIT (Copyright (c) 2023-2026 The ggml authors).

### 3. Google AI Edge EmbeddingGemma-300M
- **Runtime:** `com.google.ai.edge.litert:litert:1.4.0` (Apache 2.0)
- **Weights:** `embeddinggemma-300M_seq256_mixed-precision.tflite`
- **Tokenizer:** `sentencepiece.model` (Google SentencePiece, Apache 2.0)
- **Model Terms:** Governed by the **Gemma Terms of Use**. Freely redistributable and usable for commercial and non-commercial research and development.
- **Distribution:** Stored in app-private external storage (`${getApplicationSupportDirectory()}/embedding_gemma/`). Downloaded securely from Hugging Face or the ModelScope mirror on user demand, or imported locally via `.tflite` file picker. Never bundled into the raw APK (0 MB APK growth).
- **Integrity (TG-1, REA pass 2):** downloads are verified against the source's published SHA-256 before install (`lib/core/embedding_model.dart` — pinned bytes + hashes, cross-checked between the ModelScope mirror API and the Hugging Face tree). A mismatch is refused fail-closed; the staged file is deleted and the previous install is left untouched.

### 4. llama.cpp — GGUF validation checklist, gguf-hash manifest shape, quantization policy
- **Source:** `ggml-org/llama.cpp`, release `b13047`, commit `8b8662c3707c` (verified live 2026-12-07, REA pass 2 track 10).
- **License:** MIT License (below, kept in full per the MIT notice condition).
- **What was reused:** the parse-time validation checklist from `ggml/src/gguf.cpp` (`gguf_init_from_reader`), re-implemented in Dart in `lib/core/gguf_integrity.dart`; the per-tensor manifest-check shape from `examples/gguf-hash` (`llama-gguf-hash --check <manifest>`); the quantization catalog and `Q4_K_M` Moto G recommendation from `include/llama.h` (`LLAMA_FTYPE_*`) and `ggml/include/ggml.h` (`enum ggml_type`).
- **What was NOT taken:** no llama.cpp code is vendored or linked. No engine swap, no JNI layer, no downloader (llama.cpp has none), and no KleidiAI microkernels (license unverified in REA pass 2 — confirm at integration time, never inside this module).
- **Tests:** `test/gguf_integrity_test.dart` (header checklist, whole-file SHA-256, per-tensor manifest, split-file sets, Q4_K_M default, n_ctx contract).

> MIT License
>
> Copyright (c) 2023-2026 The ggml authors
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

### 5. llamadart — GGUF fd-load status + GPU-memory-fit contract surface (vendored Dart)
- **Source:** `leehack/llamadart`, version `0.26.0`, main `5257438473b97c297dcb7010028a162a0422bed6` (verified live 2026-12-08, REA copy pass, candidate 1 of 3).
- **License:** MIT License (below, kept in full per the MIT notice condition).
- **What was reused:** the pure-Dart contract surface only — `ModelFdStatus` + `modelFdFailure` / `modelFdUnsupported` from `lib/src/backends/llama_cpp/model_fd_api.dart`; `GpuMemoryFitStatus`, `GpuMemoryFitOutcome` / `GpuMemoryFitReport` / `GpuMemoryFitDevice`, `gpuMemoryFitSkipReason` / `gpuMemoryFitOutcome` / `gpuMemoryFitLogMessage` from `lib/src/backends/llama_cpp/gpu_memory_fit.dart` and `lib/src/core/models/config/gpu_device_info.dart`; the four exception classes they need from `lib/src/core/exceptions.dart`. Full MIT notice kept in `third_party/llamadart/LICENSE` and in each file header.
- **What was NOT taken:** no native code, no FFI resolver (`ModelFdApi.tryResolve`), no `GpuMemoryFitRequest` / `GpuMemoryFitRunner`, no backend/service/engine, no LiteRT-LM code, no tokenizer/sampler/chat-template code. The fd load and the native fit call are unwired; this slice is the status/decision contract for the shared GGUF store (`Documents/.Sovereign_GGUFs`) only.
- **Tests:** `test/llamadart_contract_test.dart` (status round-trip, every failure branch, fit skip-reason / outcome / log-message). No device, no native library, no model file needed.

> MIT License
>
> Copyright (c) 2024 Jhin Lee
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

### 6. native_exif — EXIF metadata read/write bridge (Dart + Kotlin port)
- **Source:** `cloudacy/native_exif`, version `0.8.0`, HEAD `0d644b86e85ac84d02bfb2a435a09bb4a9eddb89` (verified live 2026-12-08, REA auto-copy + auto-distill run).
- **License:** MIT License (below, kept in full per the MIT notice condition).
- **What was reused:** the whole Dart API (`Exif`, `ExifLatLong` — `fromPath`, `getAttribute` / `getAttributes`, `writeAttribute` / `writeAttributes`, `getOriginalDate`, `getLatLong`, `close`) from `lib/native_exif.dart`, and the whole Kotlin handler (`initPath`, `getAttribute`, `getAttributes`, `setAttribute`, `setAttributes`, `close`; GPS lat/long special-casing; 35-tag `getAttributes` sweep) from `android/src/main/kotlin/com/cloudacy/native_exif/NativeExifPlugin.kt`. Full MIT notice kept in both file headers. New dependency: `androidx.exifinterface:exifinterface:1.4.2` in `android/app/build.gradle` — the exact version upstream pins.
- **What was NOT taken:** the iOS Swift plugin (Tagger is Android-only); the FlutterPlugin registrant flow (Tagger registers the `MethodChannel` directly in `MainActivity.configureFlutterEngine`, like the ID3 channel); the `package:intl` dependency (Tagger has no intl — the one `DateFormat("yyyy:MM:dd HH:mm:ss")` parse in `getOriginalDate()` is hand-rolled with identical accept/reject behaviour). Channel renamed `native_exif` -> `com.sovereign.tagger/native_exif` (Tagger convention). The read/write cores are factored into `internal` helpers (`readAttribute`, `readAttributes`, `setAttributes`) for JVM unit testing; `onMethodCall` is thin delegation with the same method names, argument shapes and error codes as upstream.
- **What it is NOT:** not a duplicate of Tagger's existing EXIF surface. `ExifOrientation.kt` is a native-only orientation-transform map (read-only, framework `android.media.ExifInterface`); `lib/core/photo_editor.dart` only consumes an orientation int to pick FFmpeg flip/transpose filters (`exifCorrectionFilters`); `lib/core/media_probe.dart` is FFmpeg codec/dimension probing. Tagger had no Dart-side EXIF read/write API before this port. The Aves EXIF-orientation work in open draft PR #190 (grid-thumbnail orientation) is untouched and unrelated.
- **Tests:** `test/native_exif_test.dart` (channel-mock: init/read/write/error paths, `getLatLong` sign handling, `getOriginalDate` parsing incl. malformed -> null, close -> StateError); `android/app/src/test/kotlin/com/sovereigntagger/NativeExifBridgeTest.kt` (JVM unit test: real read/write round-trip on `test/fixtures/exif-sample.jpg` via the `internal` helpers — runs on CI Gradle, no Android SDK needed). The Dart side is unwired to any UI: no caller yet; wiring it into the photo flow is follow-up work.

> MIT License
>
> Copyright (c) 2021 cloudacy OG
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

---

## 5. User Privacy & Zero-Telemetry Covenant

Sovereign Tagger contains:
- **NO** advertising frameworks (AdMob, Unity Ads, etc.).
- **NO** telemetry, analytics, or behavioral tracking SDKs (Firebase Analytics, Crashlytics, Adjust, AppsFlyer).
- **NO** background reporting daemons.
- **NO** third-party user data synchronization.

All operations, including audio transcription, vector search, equalizing, tagging, and neural intent parsing, execute locally on the host device's CPU and GPU.

---

## 6. SBOM License Gate & GPL Carve-Out Policy

Tagger is GPLv3-by-design. The OSS Licensing / Compliance / SBOM 10-Pack (Pack 10) decoder row ("Block GPL/research deps on pull requests — Fail-closed Trivy SBOM license scan") and Golden Rule 9 are read for Tagger as follows:

- **GPL-* dependencies are blocked unless waived.** A GPL-licensed dependency may land only with an entry in `.license-waivers.json` (exact PURL — or repo path for vendored source — plus license, justification, reviewer, and expiry date).
- **AGPL-*, SSPL-*, CC-BY-NC*, and NOASSERTION are blocked unconditionally, with no waiver path.** Even a waiver entry does not admit them.
- **Trivy is the detector; the repo-owned checker is the policy.** The gate runs Trivy (license scanner, `severity: HIGH,CRITICAL`, report-only JSON) and enforces policy with `tools/check_license_waivers.py`, which fails closed on any unwaived HIGH/CRITICAL or UNKNOWN/NOASSERTION finding, any expired waiver, any never-waivable finding, any waiver/finding license mismatch, or any waiver whose PURL/version no longer matches the SBOM. Waived findings pass with a `::warning::` annotation so they stay visible in the run log.
- **Current waivers** (`.license-waivers.json`): `pkg:pub/ffmpeg_kit_extended_flutter@0.6.2` (GPL-3.0 — own GPL-by-design build) and the vendored jaudiotagger port at `android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt` (LGPL-2.1-or-later, path-scoped, no PURL exists for vendored source). Mutagen (GPL-2.0-or-later) is deliberately NOT pre-waived: the first gate run must surface its SBOM PURL, and the waive-or-pin decision (D12-c) follows from that.
- **Gate workflow** (`.github/workflows/license-sbom-gate.yml`) is applied by Glenn (token-blocked from this VM); the draft with the resolved action SHAs is in the body of the PR that landed this policy. The book's own text is not altered; this document is the authority for Tagger.
