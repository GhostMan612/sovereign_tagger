# Sovereign Tagger — Full Recursive Reconciliation Ledger

**Repo:** GhostMan612/sovereign_tagger · **Verified live head:** `e81b4870c9437b0e9e0af7b0730dd3333c929a84`
(`docs(handbooks): update CV / OCR / Drone 10-Pack Masterbook to v1.1 Patched (#143)`)
**Date:** 8 Dec 2026 ~01:46–02:10 CST · **Mode:** READ-ONLY. No branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees. No workflow edits. `spider.py` / `updater.py` never opened (PR-M blocked). No decision decided.
**Method:** live-main verification ONLY through the GitHub API (`gh api` contents/blob/tree reads + PR file lists + code search). Evidence blobs saved under `~/workspace/tagger-prs/recon-2026-12-08/evidence/`. All file:line citations below are on `e81b487` unless marked otherwise.

## Head surprise (recorded, not assumed)

The brief expected main `0138e6c`. Live main is **`e81b487`** — the landing coordinator has since merged 13 handbook PRs (#117, #132–#143; #143 is the head). Open PRs now: **#177, #147 (out of scope, landing in progress), #146, #145 (landing in progress)**. Zero open code PRs. Merged since `0138e6c`: #140–#143 + #117/#132–#139 (docs only, no code touched — verified via PR titles; the head commit message is docs-only).

## Wave-effect verdicts (verified live, not assumed)

| Claim | Verdict | Live evidence (`e81b487`) |
|---|---|---|
| T6-M2 read-timeout limb via #174 | **FIXED** | `lib/core/model_download.dart:11-39` — `ModelDownloadTimeouts`, `requestTimeout` 30 s + `readTimeout` 30 s, `timedRequest`/`timedBody`; used in `whisper_model.dart:72,88`, `whistle_model.dart:72,90`, `embedding_model.dart:426,446` (chunk loops now `await for … in ModelDownloadTimeouts.timedBody(…)`). |
| T6-M3 job wrapper via #178 | **FIXED** | `lib/core/speech_to_text.dart:196-216` `startTranscription()` returns `TranscriptionJob`; `lib/core/transcription_job.dart:1-62` — `jobId`, `progressStream`, `cancel()`, `completeError`; cancel-by-id wired at `speech_to_text.dart:206`. |
| TG-1 pinned hashes via #176 | **PARTIAL** | Hashes DONE: `lib/core/embedding_model.dart:93-96` `expectedModelSha256`/`expectedTokenizerSha256`; verified before install on download (`:472-476` `installVerifiedPart`) and import (`:158-179` `installBytes`, `:200-223` `matches`). Revision pin NOT done: URLs still `resolve/main/` (`:36-38`) and ModelScope `resolve/master/` (`:48,64`). |
| T2-M1 boot hook | **STILL OPEN** | `lib/main.dart:34` — boot does only the legacy-token sweep; zero `recoverRetainedJournal` call. `recoverRetainedJournal()` exists at `lib/core/vault_rollback.dart:418`; only callers are itself + `test/settings_restore_test.dart`. Settings UI only reports the retained journal (`lib/screens/settings_screen.dart:795-809`), offers no recover action. |
| T7-R1–R4 (#167–#170) | **ALL FIXED, hold** | R1: `lib/screens/main_shell.dart:232` early-return, `:324` guard set AFTER listeners attach. R2: `lib/tabs/tab_workbench.dart:50-57` — ReplayGain routes through `TagIO.writeWithStatus`, `success` only reports `TAGS WRITTEN ✓` (strengthened by #181's status model). R3: `lib/widgets/waveform_studio.dart:69-71` `debugPrint` in `_loadPeaks` catch. R4: `tools/check_license_waivers.py:139-142` — empty `justification`/`reviewer` raise `ValueError`. |
| GGUF lowercase `documents` | **NO DEFECT FOUND** (scoped check) | Zero lowercase `documents/` hits in the 5 GGUF-adjacent files checked (`gguf_integrity.dart`, `embedding_model.dart`, `whisper_model.dart`, `whistle_model.dart`, `model_download.dart`). `gguf_integrity.dart:34-35` comments carry the capital-D canonical path. Caveat: the GitHub code-search API rate-limited mid-run (403, 07:47 UTC), so no repo-wide grep was possible — see §5. |
| Audit #7 fixed items hold | **HOLD** | Wave PR file lists (#171–#183) touch none of `tagger_web_screen.dart`, `secret_store.dart`, `lib/main.dart`, `frame_telemetry.dart`, `widget_goldens_test.dart`, `pcm_wave_view.dart`, `ghost_tool_eval_test.dart`. #173 touched `vault_backup.dart`/`vault_rollback.dart`/`settings_screen.dart` (Seedvault sampled-integrity, additive) — manifest re-verified live: `lib/core/vault_backup.dart:152,169-199` (`vaultBackupManifestFormatVersion = 1`, per-store `sha256`, `verifyVaultBackupManifest`). T2-M2/T2-M3 hold. |

## §1 — Ledger (one row per finding)

Status key: **FIXED** · **PARTIAL** (some limbs done, a buildable or gated limb remains) · **OPEN** (VM-buildable, unbuilt) · **BLOCKED** (PR-M / workflow-scope / device-only / Glenn-decision — see §3) · **OUT OF SCOPE** (landing coordinator owns it).

### 1A — Audit #4 majors (7)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| T4-M1 | #4 | Zero frame telemetry | FIXED | `lib/core/frame_telemetry.dart` + `test/frame_telemetry_test.dart` present in tree; audit #7 verified wiring at `main.dart:27`, `main_shell.dart:1177,1220`, `photos_screen.dart:83`, Doctor baseline `settings_screen.dart:2387`. No wave PR touched these files. | #162 |
| T4-M2 | #4 | No golden tests | FIXED | `test/widget_goldens_test.dart` + 4 goldens under `test/goldens/` present in tree. No wave PR touched them. | #162 |
| T4-M3 | #4 | Wave painter without RepaintBoundary | FIXED | `lib/widgets/pcm_wave_view.dart` present in tree; audit #7 verified the boundary wrap + `test/workbench_render_test.dart`. No wave PR touched it. | #163 |
| T6-M1 | #4 | No golden tool-selection eval (12-intent Ghost) | FIXED | `test/ghost_tool_eval_test.dart` present in tree; audit #7 verified 12 fixtures + 2 mis-route tests. #175 touched `ghost_brain.dart` (Beets matcher, additive) — error shape re-verified live, see T6-m2 row. | #166 |
| T6-M2 | #4 | Model downloads: no read timeout | FIXED | `lib/core/model_download.dart:11-39`; wired in all three model paths (see wave table). | #174 |
| T6-M3 | #4 | Whisper transcribe: no async `job_id` shape | FIXED | `lib/core/speech_to_text.dart:196-216`, `lib/core/transcription_job.dart:1-62`; `test/transcription_job_test.dart`, `test/whisper_jobs_test.dart` present. | #178 |
| T3-MAJ1 | #4 | No central ThumbnailRepository; split fallback, unrotated artwork, no cache keys, no tests | BLOCKED (D1/D2 — Glenn's call) | `StorageBridge.kt:359` raw `loadThumbnail(uri, Size, null)` (null `CancellationSignal`, bare catch `:360`); fallback rotates only `:363`; `loadArtwork` `:515` raw `loadThumbnail`, MMR fallback `:518-533` with **no rotation on either leg**; zero `CancellationSignal` in file; `lib/core/storage_client.dart:142,166` defaults still 256 (not 512); no `(uri, dateModified, size)` cache keys. `#180` added `lib/services/cover_art_queue.dart` (Picard cover-art queue) — its `:36` comment names the ThumbnailRepository leg as future work; it is NOT a ThumbnailRepository. | — |

### 1B — Audit #4 minors (32)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| S12 | #4 | WebView session never ends; redirect not re-validated | FIXED | Audit #7 verified `dispose()` + re-validation. No wave PR touched `tagger_web_screen.dart`. | #148 |
| S13r | #4 | XOR `0x53` described as live backup encryption (agent-facing doc) | FIXED | Audit #7 verified SOV2 wording. No wave PR touched the `.opencode` agent file. | #155 |
| S14r | #4 | Boot-sweep failures swallowed into `debugPrint` | FIXED | Audit #7 verified `migrateLegacyTokens` returns `({migrated, failed})`, Doctor injection. No wave PR touched `secret_store.dart`/`main.dart`. | #156 |
| N3 | #4 | Tapjacking controls absent | FIXED | `MainActivity.kt:97` `setHideOverlayWindows(true)`, `:99` `filterTouchesWhenObscured = true`; #183's splash `installSplashScreen()` at `:94` coexists, guards intact. | #148 |
| T5-Q8R | #4 | `limit` unclamped into `ytsearch{limit}:` | FIXED | `bridge.py:571-583` `_clamp_search_limit` (1–50) applied at `search_media` entry; #172 touched `bridge.py` (error taxonomy) without removing the clamp. | #165 |
| T6-m2 | #4 | Ghost errors are prose, no stable code/ID echo | FIXED | `lib/services/ghost_brain.dart:31-34` `errorCode`/`errorId` on `GhostReply`; live uses `:1924,2025`. | #166 |
| T4C-1 | #4 | No benchmark harness | FIXED* | `test/benchmark_test.dart` present (audit #7: 4 benchmarks). *Residual, not a new row: no startup-time benchmark — see R19. | #164 |
| T4C-2 | #4 | onTrimMemory covers EmbeddingGemma only | PARTIAL | Dart side widened (audit #7: `memory_pressure.dart` + `main_shell.dart:1214-1215` `didHaveMemoryPressure → MemoryPressure.releaseCaches()`). Native leg still narrow: `MainActivity.kt:141-144` `onTrimMemory` forwards ONLY to `embeddingBridge`. | #164 (Dart half) |
| T4C-3 | #4 | Bare `pumpAndSettle()` (16 sites, no timeout) | FIXED | Audit #7: 0 bare sites, all 10 s timeout. No wave PR touched test pump sites. | #164 |
| T4C-4 | #4 | 15 sequential EQ prefs writes | FIXED | Audit #7: one native `saveEqPreset` call (`playback_fx.dart:143-175`). | #164 |
| T4C-5 | #4 | Raw Thread per platform call | FIXED | Audit #7: shared executors; only factory lambdas remain. `MainActivity.kt:147` `bridgeExecutor.shutdown()` in `onDestroy` (live). | #164 |
| T4C-6 | #4 | `flutter analyze --no-fatal-infos` | FIXED (by decision) | `dart.yml:29` still runs `--no-fatal-infos` — KEEP recorded in PR #164 body; closed by decision, not by change. | #164 (decision) |
| T4-blur | #4 | Animated blur cost on Mali-G57 (premise corrected: no `BackdropFilter` exists; cost is the CyberBackdrop shader) | PARTIAL | Harness exists (Doctor baseline + RESET + toggle, #163). Missing limb is device-only: Moto G before/after numbers never run. | #163 (harness) |
| N6 | #4 | OSS Pack 9 license/SBOM gate greenfield | PARTIAL | Policy + checker + waivers landed (audit #7 §3.6 verified in full). Gate itself absent: tree lists exactly 2 workflow files (`dart.yml`, `android-native.yml`); no `*license*`/`*sbom*`/`*trivy*` workflow. No SBOM generated, no Trivy run, no artifact. | #149 (non-workflow files) |
| S6py | #4 | `spider.py:_get` follows redirects with no validation | BLOCKED (PR-M) | Not opened, not verified, per standing block. Dart half holds (`dart_spider.dart` secure redirect). | — |
| N1 | #4 | pCloud OAuth deprecated implicit flow + unverified custom scheme | BLOCKED (Glenn decision + pCloud console step) | `lib/core/cloud_pcloud.dart:25` `_tokenFlow = 'token'`, `:48` `response_type: token`, `:60` fragment parse; `:77` token still sent as `auth` query param (S9 standing). | — |
| N2 | #4 | No user-auth binding on Keystore vault keys | BLOCKED (Glenn decision) | Code search pre-rate-limit: 0 `BiometricPrompt` / `setUserAuthenticationRequired` hits repo-wide. | — |
| N4 | #4 | CI tag pins, M7 open, zero secret/SBOM/manifest gates | BLOCKED (workflow-scope) | `dart.yml:17,20` `checkout@v4`, `flutter-action@v2`; still `pull_request: branches: [main]` (`:7-8`); no `concurrency:`/`paths:`/`timeout-minutes`; `android-native.yml:33,35,41,107` all tags. M7 patch still unpushed. | — |
| N5 | #4 | 16 KB: no readelf gate; FFmpegKit AAR alignment unverified | BLOCKED (workflow-scope, gate half) | No readelf gate in either workflow (verified full `dart.yml`, 41 lines). Code half is TG-2 (VM-doable, §2 R14). Play 1 Feb 2027 API-35+ block still the standing date (not re-checked this run). | — |
| T4-16KB | #4 | 16 KB ELF gate in CI (same gap as N5/OQ5) | BLOCKED (workflow-scope) | Same as N5 — one gate fixes both; no gate exists. | — |
| T3-M1 | #4 | +faststart missing on stream-copy MP4/M4A outputs | OPEN | Re-encode branch has it (`video_dsp_builders.dart:26`); copy branches do NOT: `:124,126` clip (`-c copy`), `:186` mute (`-c:v copy`), `:188` M4A extract, `:199` mux (`-c:v copy`). | — |
| T3-M2 | #4 | No cover-art cap; Id3Tagger writes artwork bytes as-is | OPEN | `Id3Tagger.kt:144-161` `writeArtwork` reads `imageSize` but applies no downscale / byte cap on any branch (FLAC, Vorbis, ID3). | — |
| T3-M3 | #4 | Whisper download: no Range resume, no disk-space check | OPEN | `whisper_model.dart:69-98` — single GET, no `Range` header, no `StatFs`/`availableBytes` anywhere in the file; `.part` handling unchanged from audit #4. (SHA-256 + atomic rename already built; read timeout now built via #174.) Disk-check threshold is D5-gated — Range-resume half is VM-doable, see §2 R7. | — |
| T3-M4 | #4 | No wall-clock timeout on Dart-side FFmpeg jobs; hung session wedges serialized queue | OPEN | `lib/core/ffmpeg_executor.dart:54-123` `_drain` awaits `session.executeAsync` with no timeout/`Timer`; `cancelCurrent` (`:39-52`) exists but nothing calls it on a timer. Same gap as T6-m3 — one fix closes both. | — |
| T3-M5 | #4 | Pack 9 CI tests don't exist: no <500 ms abort-latency test, no PCM-MD5 invariance test | OPEN | Tree grep: no abort-latency or MD5 test file; only pre-launch cancellation tests exist (`test/ffmpeg_prelaunch_cancellation_test.dart`). | — |
| T3-M6 | #4 | Voice capture uses `MIC`, not `VOICE_RECOGNITION` | OPEN | `PcmRecorderBridge.kt:56` `AudioRecord(MediaRecorder.AudioSource.MIC, …)` — unchanged. 16 kHz mono already correct. Device-verifiable only for the effect; the code change is VM-doable. | — |
| T3-M7 | #4 | No VAD/Silero gating before Whisper | OPEN | Code search pre-rate-limit: 0 `Silero`/`VAD` hits in `lib/`+`android/`+`test/`. Post-hoc `_silencePhrases` filter still the only layer (`speech_to_text.dart`). | — |
| T3-M8 | #4 | No batch resume persistence for large tag batches | OPEN | `lib/tabs/tab_pipeline.dart:47` in-memory `List<BatchItem> _queue`; zero persistence (no SharedPreferences/store writes for queue state in the file). #182 (Phonograph staged tag-edit) touches Forge only, not the Pipeline queue. | — |
| T3-M9 | #4 | No LRC export of Whisper segments; timestamps thrown away | PARTIAL | Converters BUILT: `lib/core/srt_format.dart:94-110` `srtToVtt`/`srtToLrc`. NOT WIRED: zero production callers (checked `speech_to_text.dart`, `tab_workbench.dart`, `ghost_brain.dart`); `_runJob` still deletes the `.srt` in `finally` (`speech_to_text.dart:257`), and `transcribe()` deletes at `:191`. | #178 (converters only) |
| T6-m1 | #4 | IS_PENDING orphans on export failure; unchecked `update()`; no `.tmp`/rename on legacy branches | OPEN | `StorageBridge.kt:1031-1058` `exportTextToDownloads` and `:1256-1290` `exportConfig`: `update()` return unchecked, `catch → null` with NO row delete (orphan `IS_PENDING=1` row remains; null output stream would publish an empty file). Photo export paths (`:162-234`) already check + delete — pre-audit-#4 hardening, not the named functions. | — |
| T6-m3 | #4 | No wall-clock timeout on FFmpeg jobs (same gap as T3-M4) | OPEN | Same evidence as T3-M4. One fix closes both rows; do not build twice. | — |
| T4-JSON | #4 | JSON-path costs (whole-file rewrite per mutation; O(n·256) vector query) | BLOCKED (PR-N decision) | No rewrite landed; audit #7 records shapes only. Glenn's PR-N call (Drift vs JSON) still open. | — |

### 1C — Audit #5 majors (5)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| T2-M1 | #5 | Restore has no staging/rollback; mid-restore crash leaves half-restored state | PARTIAL | In-process limbs FIXED: `lib/core/vault_rollback.dart:582` `runStagedBackupRestore` (snapshot → journal → apply → rollback), `:418` `recoverRetainedJournal`, `test/settings_restore_test.dart` (916 lines). Missing limb 3: no boot hook (`main.dart:34` only the token sweep), no Settings recover action; journal deliberately omits secrets (`vault_rollback.dart:409` `secretValues: <String, String>{}`), so journal-based recovery is not full even once hooked. #173 touched these files additively (sampled integrity) without adding a hook. | #150 (limbs 1,2,4) |
| T2-M2 | #5 | No manifest.json / per-store SHA-256 digests | FIXED | `lib/core/vault_backup.dart:152` format version 1, `:169-199` manifest build/verify, per-store `sha256` at `:165,239-240`. Re-verified live after #173 touched the file. | #157 |
| T2-M3 | #5 | Older-version restores silently lossy; playlists had no schema version | FIXED | Audit #7 verified v1 warning + playlist `schemaVersion = 1` + future-version refusal. #173 touched `settings_screen.dart` additively; the v1-warning path was not in #173's file list scope beyond additive backup-status code, and the label/behaviour was verified in the T2-m2 row below. | #157 |
| T4Q-M1 | #5 | Zero rotation / rebuild-survival / process-death tests | FIXED | `test/config_change_resilience_test.dart` (602 lines) present; audit #7 verified per-surface tests + duplicate-collector assertion. Device acceptance leg still owed (Moto G) — a device leg, not a code row. | #152 |
| T4Q-M2 | #5 | No physical-device result log; README baseline unauditable | FIXED (repo side) | `docs/qa/README.md` + `docs/qa/runs/2026-12-06_example.json` in the D15-decided shape (one JSON per run, `pass \| fail \| flaky \| quarantined`). First measured run still owed — device leg, see TG-5. | #154 |

### 1D — Audit #5 minors + info (9 + 1)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| T2-m1 | #5 | PBKDF2 250k below OWASP 600k floor | FIXED | Audit #7 verified `DEFAULT_PBKDF2_ITERATIONS = 600000` + `SOV2:P:600000:` + stored-count decrypt. No wave PR touched `StorageBridge.kt` KDF code (#179/#181 touched `Id3Tagger.kt`/`tag_io.dart`, not KDF). | #160 |
| T2-m3 | #5 | Fixed export filename overwrites previous backup | FIXED | Audit #7 verified `uniqueBackupFileName()` timestamped exports. | #160 |
| T2-m4 | #5 | No free-space preflight on backup/restore | FIXED | Audit #7 verified 2× backup / 2.2× restore preflight, fail-closed. | #160 |
| T2-m2 | #5 | Media files NOT backed up; only indexes/history/playlists | PARTIAL | Label FIXED: `lib/screens/settings_screen.dart:2632` `"INDEXES ONLY — SETTINGS, EQ, QUEUE AND VAULT INDEXES. MEDIA FILES ARE NOT INCLUDED."` Bundling itself still open — D-T2-3 (Glenn's call). Restores still do not report dangling paths. | #160 (label only) |
| T2-m5 | #5 | No golden archive fixtures; `_restoreAll()` has no test coverage | PARTIAL | Fixtures + payload tests FIXED: golden v1/v2 + `.sov2` fixtures committed, `test/settings_restore_test.dart` (916 lines). Missing limb: **0 `testWidgets` in that file** — the `_restoreAll()` UI method itself (file picker, passphrase prompt, status-line sync) still has zero widget coverage. | #161 (fixtures) |
| T2-m6 | #5 | D2D posture split-brain: plaintext index files transfer, prefs do not | BLOCKED (D-T2-1 decision) | Rules files unchanged per audit #7; posture still undocumented anywhere. Decision D-T2-1 (exclude-everything vs document the split) open. | — |
| T4Q-m1 | #5 | `initializeGlobalListener` no init guard / stored subscriptions | FIXED | Guard verified live at `main_shell.dart:232,324` (see T7-R1 row — same code, fix holds). | #153 |
| T4Q-m2 | #5 | `SovereignAudioHandler` 5 bare subscriptions, no dispose | FIXED | Audit #7 verified stored subscriptions + idempotent `dispose()`. No wave PR touched `audio_handler.dart`. | #153 |
| T4Q-m3 | #5 | No process-death restore test for playlist/queue/chains | PARTIAL | Test exists: `test/config_change_resilience_test.dart:557` `'detached persist restores playlist and chains'`. Missing limbs (verified by reading `:557-601`): `AppLifecycleState.detached` is never driven (word appears only in the test name); chains verified from a hand-written prefs value, not the real persist path; the `detached` branch itself (`main_shell.dart:1206-1207`) is never exercised. | #152 (test exists) |
| T2-i1 | #5 | INFO — Argon2id does not exist in the repo | BLOCKED (D-T2-2 decision) | Code search pre-rate-limit: 0 `argon` hits. No Bouncy Castle / libsodium JNI / KDF beyond platform PBKDF2. | — |

### 1E — Audit #3 carried items (11)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| Q2 | #3 | Operative M2 guard / H6 save have no test | FIXED | `lib/workbench/workbench_filter_chain.dart` + `test/workbench/workbench_filter_chain_test.dart` present in tree; audit #7 verified 18 pure tests + SAVE PRESET widget tests. | #151 |
| Q10 | #3 | Widget tests query by copy text; zero `find.byKey` | FIXED | Audit #7 verified 98 `find.byKey` lines across 12 test files + 25 `ValueKey` hooks. No wave PR removed keys. | #159 |
| C1 | #3 | M7: workflows only run on `pull_request: branches: [main]` | BLOCKED (workflow-scope) | `dart.yml:7-8` still `pull_request: branches: [main]`; M7 patch still unpushed (`~/workspace/tagger-prs/audit-fixes/m7-workflow.patch`). | — |
| C2 | #3 | `dart.yml` has no `concurrency:` | BLOCKED (workflow-scope) | Full `dart.yml` read (41 lines): no `concurrency:`. | — |
| C3 | #3 | `dart.yml` has no `paths:` filters | BLOCKED (workflow-scope) | Full `dart.yml` read: no `paths:`. | — |
| C4 | #3 | Action pins are tags, not SHAs | BLOCKED (workflow-scope + Glenn decision) | `dart.yml:17,20` `@v4`/`@v2`; `android-native.yml:33,35,41,107` tags. SHA-vs-tag is Glenn's call. | — |
| C5 | #3 | No `$GITHUB_STEP_SUMMARY` test counts; failure-log artifact is `if: success()` not `if: always()` | BLOCKED (workflow-scope) | Not re-verified line-by-line (workflow file, same files as C1–C4 — no STEP_SUMMARY step exists in the 41-line `dart.yml` read). | — |
| C6 | #3 | No `workflow_dispatch` on either workflow | BLOCKED (workflow-scope) | Full `dart.yml` read: no `workflow_dispatch`. | — |
| C7 | #3 | `dart.yml` job has no `timeout-minutes` | BLOCKED (workflow-scope) | Full `dart.yml` read: no `timeout-minutes`. (Android `:27` = 45, per audit #3.) | — |
| C8 | #3 | `fail-fast: false` on 2-leg Android matrix burns minutes on failure | BLOCKED (workflow-scope; no change proposed) | Recorded trade-off, no change proposed. Workflow-scope by location. | — |
| C9 | #3 | No release practice at all (no `release.yml`, tags, `SHA256SUMS`) | BLOCKED (Glenn decision) | No `release.yml` in tree (only 2 workflow files). Only when Glenn wants a tagged release. | — |

### 1F — Audit #7 new regressions (4)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| T7-R1 | #7 | Init guard set before awaited init; throw permanently disables global audio listener | FIXED | `main_shell.dart:232` early-return, `:324` guard set after all listeners attach (verified by reading `:225-330`). | #167 |
| T7-R2 | #7 | Failed ReplayGain tag write reported "TAGS WRITTEN ✓" | FIXED | `tab_workbench.dart:50-57` — `TagIO.writeWithStatus` switch; only `success` reports `TAGS WRITTEN ✓`, all other statuses report `Tag Write Failed`. Strengthened by #181. Device check (scan ReplayGain on an unwritable file) still owed — device leg, not a code row. | #168 (+ #181) |
| T7-R3 | #7 | `_loadPeaks` swallows all peak-extraction errors silently | FIXED | `waveform_studio.dart:69-71` `debugPrint('WaveformStudio: peak extraction failed …')` in the catch. | #169 |
| T7-R4 | #7 | License checker does not enforce justification/reviewer on waivers (dormant) | FIXED | `tools/check_license_waivers.py:139-142` — missing `justification`/`reviewer` raises `ValueError`. Shipped waivers untouched. | #170 |

### 1G — TG sweep, 7 Dec 2026 (10; TG-3 is a duplicate of T2-M1 limb 3, not double-counted)

| ID | Source | Title | Status | Live evidence (`e81b487`) | Fixed by |
|---|---|---|---|---|---|
| TG-1 | sweep | EmbeddingGemma downloads have no SHA-256 verification | PARTIAL | See wave table: hashes + `ModelDigest` verification on download AND import paths. Residual: revision pin (`resolve/main/` still live at `embedding_model.dart:36-38`). | #176 (hash half) |
| TG-2 | sweep | No NDK hardening flags in the only CMakeLists; no 16 KB page-size flag | OPEN | `android/app/src/main/cpp/CMakeLists.txt` (28 lines, read in full): only `CMAKE_CXX_STANDARD 17` + arm64 `libneedle.a` import; zero hardening flags, zero `max-page-size`. CI readelf gate is the workflow half (N5, blocked). | — |
| TG-3 | sweep | T2-M1 residual: `recoverRetainedJournal` has zero production callers, no boot hook | PARTIAL (dup of T2-M1) | Same evidence as T2-M1. Counted once, under T2-M1. | #150 (partial) |
| TG-4 | sweep | Only 2 of 18 handbook sets on main; 16 handbook PRs open with README conflicts | OUT OF SCOPE (landing in progress) | Landing coordinator has since merged #117, #132–#143 (13 of 16). Remaining open: #145, #146 (landing in progress) + #147/#177. Do not touch. | Landing coordinator |
| TG-5 | sweep | QA D15 ledger empty — zero measured run records | BLOCKED (device-only) | `docs/qa/runs/` holds exactly one file, `2026-12-06_example.json` (`git_sha: "example"`). Needs a real Moto G run + committed JSON. | — |
| TG-6 | sweep | `docs/REPO_STATE.md` absent on main | OUT OF SCOPE (landing in progress) | #147 (draft) is the vehicle; #177 also carries a refreshed REPO_STATE. Do not touch. | Landing coordinator |
| TG-7 | sweep | `.blueprints/CURRENT_STATE.md` stale (last entry 2 Dec) | OPEN | Head of file still the 2 Dec PR #91–#94 closeout; no record of the Dec 6–8 waves (T7R #167–#170, REA waves #171–#183, handbook merges #117/#132–#143, main `e81b487`). Docs-only, VM-doable. Not in landing scope (landing scope is `docs/handbooks/`, `docs/decisions/`, `docs/state/`, `docs/REPO_STATE.md`). | — |
| TG-8 | sweep | `AGENTS.md` toolchain section stale (AGP/KGP versions) | OPEN | `AGENTS.md:103` still: "`AGP 9.0.1 / KGP 2.3.20 / Gradle 9.1.0` are at ceiling" vs actual AGP 9.1.1 / KGP 2.4.20. One-line correction, VM-doable. | — |
| TG-9 | sweep | ACRCloud F-Droid isolation is doc-only; proprietary binaries ship in every build | OPEN | Code search pre-rate-limit: 0 `productFlavors` hits. Proprietary `.jar` + 4-ABI `.so` still committed in-tree (per sweep; not re-listed this run — file-list check only). Flavor is VM-doable; recording the evaluation-license redistribution terms is Glenn's call if restrictive. | — |
| TG-10 | sweep | FFmpegKit hook SHA verification is best-effort (silently skips) | BLOCKED (external package) | The hook lives in the published `ffmpeg_kit_extended_flutter 0.6.2` package (pub-cache), NOT in this repo — no in-repo file to fix. Fixing it needs a fork/patch of the package or upstream change; not VM-doable as a repo PR. | — |

### 1H — Audit #6 (QA v1.2 delta) + open questions (not counted as findings)

- Audit #6: **0 new findings.** QA-D11 (book had no timestamp/suite name) CLOSED book-side by v1.2; the repo side (T4Q-M2) is FIXED per §1C. Book note T6-C10 (v1.2 title metadata overstates the patch — only M15 changed) is an INFO-class book note, not a repo finding; it now lives on main via merged #117 (landing coordinator's scope to correct if wanted — out of scope here).
- OQ1 (fresh-tag ID3v2 version): **NARROWED by #179** — `Id3Tagger.kt:59-67` `setDefaultId3v2Version`, `:85-86` existing-tag version preserved via `TagOptionSingleton.setID3V2Version`. The default value itself is still Glenn's call (D2-adjacent). Not a finding row; no build until Glenn picks the default.
- OQ2 (GEOB/PRIV preservation), OQ3 (Q5_1 vs FFmpegKit whisper filter), OQ4 (filter resampling non-16 kHz input): still open questions, device/library-verification only — no code row.
- Related wave work that closes NO audit row (recorded so builders don't double-claim): #173 Seedvault sampled backup-integrity verification (`lib/core/backup_status.dart`, new; additive — does not close T2-m2/m4/m5); #180 Picard cover-art queue (`lib/services/cover_art_queue.dart` — does not close T3-MAJ1); #182 Phonograph staged tag-edit model (`lib/core/forge_edit.dart`, Forge only — does not close T3-M8 Pipeline batch resume); #171 YTDLnis orchestrator, #172 NewPipe error taxonomy, #175 Beets matcher, #176 gguf-hash (TG-1 hash half), #181 Poweramp write-status discipline (strengthens T7-R2).

## §2 — RANKED VM-DOABLE work list (for build workers, highest value first)

Rules for every item: one PR per item, draft first, merge only under the standing green+clean rule (not this ledger's job to merge); run `flutter analyze` + `flutter test` (Flutter 3.47.7 on this VM per TOOLS.md, `TMPDIR=~/workspace/...` + `--concurrency=1`); run the Python suite after any Python touch; verify the diff hunk-by-hunk against the acceptance criteria below. **Must NOT touch, on any item:** `spider.py` / `updater.py` (PR-M), `.github/workflows/*`, `docs/handbooks/`, `docs/decisions/`, `docs/state/`, `docs/REPO_STATE.md`, PRs #145/#146/#147/#177 or their branches. Do not decide any §11 decision; record assumptions in the PR body.

### R1 — T2-M1 / TG-3: boot hook + Settings action for `recoverRetainedJournal()` [MAJOR residual]

- **What to build:** call `recoverRetainedJournal()` at boot in `lib/main.dart` (after the prefs/token sweep at `:34`), and add a Settings "Recover retained restore journal" action surfacing `journalRetained`/`journalPath` (the UI already reports them at `settings_screen.dart:795-809` — add the action next to that status, don't invent a new screen).
- **Files:** `lib/main.dart`, `lib/screens/settings_screen.dart`, `test/settings_restore_test.dart` (extend; add a test asserting a retained journal is recovered on the next boot — the seam exists at the existing `recoverRetainedJournal` test).
- **What "fixed" looks like:** a mid-restore process death leaves a retained journal that the next boot recovers automatically (or via the Settings action), with a visible status line; `recoverRetainedJournal` has production call sites.
- **Acceptance:** (1) boot test: write a retained journal, boot, pre-restore state recovered; (2) no boot crash when no journal exists; (3) existing `settings_restore_test.dart` suite green; (4) the journal's secrets omission (`vault_rollback.dart:409`) is surfaced in the UI text (recovery is partial by design — do NOT silently claim full recovery).
- **Must NOT touch:** the in-process rollback path (`runStagedBackupRestore`) — no behaviour change there; no workflow files; no D-T2-5 re-litigation (record the prefs-snapshot scope as the standing assumption).

### R2 — T3-M4 + T6-m3: wall-clock watchdog on Dart-side FFmpeg jobs (one fix, two rows)

- **What to build:** a per-job watchdog timer in `lib/core/ffmpeg_executor.dart` (`_drain`, `:54-123`) that calls `session.cancel()` + completes the future with `TimeoutException` after N seconds (model on `bridge.py:214-237`, including its honest abandon-not-kill note if the native session ignores cancel). Pick N, record it in the PR body.
- **Files:** `lib/core/ffmpeg_executor.dart`; tests in `test/workbench_queue_test.dart` (extend) and/or a new `test/ffmpeg_watchdog_test.dart`.
- **What "fixed" looks like:** a hung native job is cancelled by the watchdog and the serialized queue drains; later jobs (including Whisper) are not wedged.
- **Acceptance:** (1) stubbed hung session → job future completes with `TimeoutException` within the watchdog window; (2) queue drains after the timeout; (3) normal jobs unaffected; (4) `flutter analyze` clean.
- **Must NOT touch:** the Python bridge timeout (already built); `speech_to_text.dart` job shape (already built by #178).

### R3 — T3-M1: `+faststart` on the four stream-copy MP4/M4A branches

- **What to build:** append `-movflags +faststart` on the MP4/M4A copy branches in `lib/workbench/video_dsp_builders.dart:124,126` (clip), `:186` (mute), `:188` (M4A extract), `:199` (mux). mkv/webm outputs stay flag-free. If a single-pass flag proves unsafe with `-c copy` on device, the fallback is a second remux pass — verify by probing, don't guess.
- **Files:** `lib/workbench/video_dsp_builders.dart`; tests in `test/workbench_dsp_test.dart` (extend).
- **What "fixed" looks like:** every MP4/M4A output emits `moov` before `mdat`.
- **Acceptance:** assert via the existing `faststart_moov_before_mdat` probe (`media_forensics.dart:444`) in tests; re-encode branch (`:26`) unchanged.
- **Must NOT touch:** the mkv default branch (`:28`, correctly flag-free); the re-encode path.

### R4 — T3-M9: keep the transcription sidecar + wire the VTT/LRC converters (PARTIAL → FIXED)

- **What to build:** stop deleting the `.srt` in `lib/core/speech_to_text.dart` (`:191` in `transcribe()`, `:257` in `_runJob`'s `finally`) — keep it as a sidecar next to the transcription — and call the existing converters (`lib/core/srt_format.dart:94-110` `srtToVtt`/`srtToLrc`, built by #178, zero production callers) so a `.lrc` (and/or `.vtt`) file is written alongside. Minimal UI: the workbench Whisper path surfaces the sidecar path; do not build a new export screen.
- **Files:** `lib/core/speech_to_text.dart`; tests in `test/srt_format_test.dart` (extend to the keep-sidecar behaviour) and/or `test/whisper_jobs_test.dart`.
- **What "fixed" looks like:** after a workbench transcription, the `.srt` sidecar AND a `.lrc` file exist next to the audio; timestamps are no longer thrown away.
- **Acceptance:** (1) transcription leaves `.srt` + `.lrc` sidecars; (2) `.lrc` content matches the SRT cues (`[mm:ss.xx]` stamps); (3) cancel path still cleans up (no orphan on cancel — state the behaviour in the PR body).
- **Must NOT touch:** `lib/core/srt_format.dart` converters (already correct); the `TranscriptionJob` shape.

### R5 — T3-M2: cover-art cap (≤1000×1000 px, sRGB JPEG Q=85, <300 KB)

- **What to build:** normalize artwork in `Id3Tagger.kt:144-161` `writeArtwork` (or in Forge before `TagIO.write` — builder decides, one place only) so an oversized cover is downscaled/re-encoded to the Pack 8 cap before being written.
- **Files:** `android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt` (preferred); `lib/tabs/tab_forge.dart:333-341` `_setCover` only if the native route can't do it.
- **What "fixed" looks like:** a 4000 px / 2 MB cover is stored at ≤1000 px / <300 KB.
- **Acceptance:** test-asserted with an oversized fixture (JVM/instrumentation harness — the harness choice is part of the plan, as in PR-T3B); all three tag branches (FLAC, Vorbis, ID3) capped.
- **Must NOT touch:** the tag-write path itself (`TagIO.write`, ReplayGain path — T7-R2 fix must keep passing).

### R6 — T3-M8: persist Pipeline batch status + resume unfinished tracks

- **What to build:** persist per-track `PENDING`/`DONE`/`FAILED` status for the Pipeline batch queue (existing store or a small table — builder decides) and resume unfinished tracks on reopen, replacing the in-memory-only `List<BatchItem> _queue` (`lib/tabs/tab_pipeline.dart:47`).
- **Files:** `lib/tabs/tab_pipeline.dart`; store file(s) as needed; tests (new `test/pipeline_batch_resume_test.dart` or extend `test/workbench_queue_test.dart` — builder decides).
- **What "fixed" looks like:** cancel or phone call mid-batch loses no per-track progress; reopening resumes unfinished tracks.
- **Acceptance:** (1) kill/reopen simulation: tracks completed before the kill stay `DONE`, unfinished resume; (2) no duplicate processing of `DONE` tracks; (3) queue UI unchanged.
- **Must NOT touch:** the Forge staged-edit model (`lib/core/forge_edit.dart`, #182) — different surface.

### R7 — T3-M3 (Range half): resume Whisper downloads from existing `.part`

- **What to build:** resume from the existing `.part` length via `Range: bytes=N-` in `lib/core/whisper_model.dart` (`_ensureOnce`, `:69-98`); keep `.part` across failures instead of deleting it. Do NOT build the disk-space preflight in this item — its threshold is D5 (Glenn's call); record that the preflight is still owed.
- **Files:** `lib/core/whisper_model.dart`; tests (extend the Whisper download tests).
- **What "fixed" looks like:** an interrupted 141 MB download resumes from the `.part` length instead of restarting; a failed download leaves a resumable `.part`.
- **Acceptance:** (1) test with a stubbed server: partial `.part` + `Range` request → completed file verifies against the pinned SHA (`a03779c8…`); (2) cancel/failure keeps `.part`; (3) SHA-256 + atomic rename behaviour unchanged.
- **Must NOT touch:** the pinned model/SHA (`whisper_model.dart:14-18`); the read-timeout path (#174).

### R8 — T6-m1: export failure hygiene (`exportTextToDownloads` / `exportConfig`)

- **What to build:** in `StorageBridge.kt:1031-1058` (`exportTextToDownloads`) and `:1256-1290` (`exportConfig`): delete the MediaStore row on write failure (no orphan `IS_PENDING=1` row), check the `update()` result when publishing (`IS_PENDING=0`), and handle a null output stream (must not publish an empty file). Route legacy (pre-Q) branches through `.tmp`+rename.
- **Files:** `android/app/src/main/kotlin/com/sovereigntagger/StorageBridge.kt` (those two functions only).
- **What "fixed" looks like:** a failed export leaves no orphan row and no empty published file; a null stream is an error, not a silent success.
- **Acceptance:** (1) write-failure test (or reasoned manual verification path — the harness choice is the builder's, recorded in the PR body); (2) photo export paths (`:162-234`, already hardened) untouched and still passing.
- **Must NOT touch:** `exportPhotoToPictures` / `exportPhotoFileToPictures`; the backup `exportConfig` callers' contract (return value stays `String?` filename / null on failure).

### R9 — T3-M5: abort-latency + PCM-MD5 invariance tests

- **What to build:** (1) Dart test asserting in-flight `FFmpegExecutor.cancelCurrent` resolves the job future within 500 ms using the existing seams; (2) PCM-MD5 test — decode a golden fixture to raw PCM before/after `TagIO.write`, assert identical hashes. The JVM/instrumentation harness for the Kotlin writer is part of the plan (as in PR-T3C).
- **Files:** new `test/ffmpeg_abort_latency_test.dart` (or extend `test/ffmpeg_prelaunch_cancellation_test.dart`); PCM-MD5 test + fixture as the harness requires.
- **What "fixed" looks like:** both tests exist and pass in CI; the abort-latency test fails if cancellation regresses to pre-launch-only.
- **Acceptance:** (1) abort-latency test asserts <500 ms resolution on an in-flight job; (2) PCM-MD5 test asserts identical hashes across a tag write; (3) no production-code change unless the tests expose a real bug (if they do, file it — don't silently widen the PR).
- **Must NOT touch:** production FFmpeg/tag code except to fix a bug the tests prove.

### R10 — T3-M7: VAD / energy gate before Whisper

- **What to build:** gate dead air before the model runs — energy-gate the 16 kHz PCM (or Silero VAD per the book) in the voice path before `transcribeToSrt`; keep the `_silencePhrases` post-hoc filter as the second layer.
- **Files:** `lib/core/voice_input.dart` and/or `lib/core/speech_to_text.dart` (voice path only); tests (new or extend `test/whisper_command_test.dart`).
- **What "fixed" looks like:** silence/dead air never reaches the Whisper filter (no hallucination on silence); real speech passes through unchanged.
- **Acceptance:** (1) silence fixture → no model call (or a clean "no speech" result without hallucinated text); (2) speech fixture → transcription unchanged; (3) the post-hoc phrase filter still runs.
- **Must NOT touch:** the Whisper filter chain itself (`speech_to_text.dart:131`); the 16 kHz recording path.

### R11 — T3-M6: `VOICE_RECOGNITION` audio source (one-word change + device note)

- **What to build:** change `MediaRecorder.AudioSource.MIC` → `VOICE_RECOGNITION` at `PcmRecorderBridge.kt:56`. Nothing else.
- **Files:** `android/app/src/main/kotlin/com/sovereigntagger/PcmRecorderBridge.kt`.
- **What "fixed" looks like:** voice capture bypasses OEM AGC/noise-suppression that distorts speech features.
- **Acceptance:** code change + a device-verification note in the PR body (Moto G: record a voice sample before/after; the effect is device-verifiable only — do not claim an unmeasured improvement).
- **Must NOT touch:** the 48 kHz workbench recording path (separate, unaffected); sample rate / channel config.

### R12 — T2-m5 (widget limb): widget coverage for `_restoreAll()`

- **What to build:** widget test(s) exercising the Settings restore UI method `_restoreAll()` — file picker, passphrase prompt, status-line sync — which currently has zero coverage (`test/settings_restore_test.dart` has 0 `testWidgets` across 916 lines).
- **Files:** `test/settings_restore_test.dart` (extend) and/or a new `test/settings_restore_widget_test.dart`.
- **What "fixed" looks like:** at least one widget test drives the restore UI path end-to-end (fixture restore → status line shows success/failure).
- **Acceptance:** (1) the test fails if the status line stops updating; (2) uses only the existing golden fixtures (synthetic data, throwaway passphrase); (3) full suite green.
- **Must NOT touch:** production restore logic (test-only PR unless the tests expose a real bug).

### R13 — T4Q-m3 (test limb): drive `AppLifecycleState.detached` in the process-death test

- **What to build:** extend `test/config_change_resilience_test.dart:557` (`'detached persist restores playlist and chains'`) to actually drive `AppLifecycleState.detached` (currently never driven — the word appears only in the test name), verify chains through the real persist path (currently a hand-written prefs value), and exercise the `detached` branch itself (`main_shell.dart:1206-1207`).
- **Files:** `test/config_change_resilience_test.dart` (test-only).
- **What "fixed" looks like:** the test fails if the `detached` persist path stops firing; chains round-trip through the real `_persistChains` path, not a hand-written value.
- **Acceptance:** (1) `detached` is driven in the test; (2) playlist + chains assert equality after a simulated kill/relaunch; (3) the test is sensitive, not vacuous (verify by temporarily breaking the persist path in a scratch run, then restoring).
- **Must NOT touch:** production lifecycle code (test-only PR unless the test exposes a real bug).

### R14 — TG-2: NDK hardening flags + 16 KB page-size flag in CMakeLists

- **What to build:** add the standard hardening flags (`-fstack-protector-strong`, `-D_FORTIFY_SOURCE=2`, `-Wl,-z,relro,-z,now`, `-fcf-protection` where applicable) + `-Wl,-z,max-page-size=16384` to `android/app/src/main/cpp/CMakeLists.txt` (28 lines, currently only `CMAKE_CXX_STANDARD 17` + the arm64 `libneedle.a` import).
- **Files:** `android/app/src/main/cpp/CMakeLists.txt` only.
- **What "fixed" looks like:** the `sovereign_whistle` `.so` builds with hardening + 16 KB max-page-size on all ABIs (arm64-v8a with needle, other ABIs without).
- **Acceptance:** (1) flags present in the file for every ABI branch; (2) CI Android build green on the PR head (the readelf gate itself is workflow-scope, Glenn applies — do not attempt it); (3) no other native file touched.
- **Must NOT touch:** `.github/workflows/*`; `libneedle.a` itself; any Dart code.

### R15 — TG-9 (flavor half): ACRCloud Gradle flavor for a pure F-Droid build

- **What to build:** add `productFlavors` (with a `flavorDimensions`) to the Android build so the ACRCloud bridge (proprietary `.jar` + 4-ABI `.so`) can be excluded from a pure F-Droid main build, matching what `LICENSES.md` §3 already claims is possible. Record the ACRCloud evaluation-license redistribution terms verbatim if they are public and permissive; if the terms restrict redistribution, STOP and record it as Glenn's call — do not guess the license.
- **Files:** `android/app/build.gradle` (+ `build.gradle.kts` if that is where flavors live — verify first); `LICENSES.md` §3 only for the terms note.
- **What "fixed" looks like:** a flavor build exists that excludes the ACRCloud binaries; the default build is unchanged.
- **Acceptance:** (1) flavor builds in CI (or a documented local-build verification if CI can't build flavors); (2) default flavor byte-identical behaviour (existing tests green); (3) `AcrCloudBridge.kt` / `MetadataSources.acrConfigured()` graceful fallback still works when keys are absent.
- **Must NOT touch:** the ACRCloud integration code itself; the committed proprietary binaries (do not delete them in this PR).

### R16 — TG-1 (residual limb): pin the EmbeddingGemma HF revision

- **What to build:** change the model/tokenizer URLs in `lib/core/embedding_model.dart:36-38` from `resolve/main/` to `resolve/<sha>/` using the live HF commit SHA for `litert-community/embeddinggemma-300m` (fetch it live at build time; **do not guess it**). Same for the ModelScope mirrors (`:48,64`, `resolve/master/` → pinned) if ModelScope revisions are addressable; if not, record that and pin HF only.
- **Files:** `lib/core/embedding_model.dart`; test update if any test asserts the URL.
- **What "fixed" looks like:** the download target is a pinned revision, not a moving branch; combined with the #176 SHA-256 verification, a changed upstream file fails closed twice over.
- **Acceptance:** (1) pinned SHA verified live against HF at build time and recorded in the PR body; (2) existing `gguf_integrity_test.dart` / embedding tests green; (3) expected SHA-256 constants unchanged.
- **Must NOT touch:** the SHA-256 verification logic (#176); the mirror fallback order.

### R17 — TG-7: refresh `.blueprints/CURRENT_STATE.md`

- **What to build:** one registry update recording main `e81b487`, the Dec 6–8 waves (T7R #167–#170, REA waves #171–#183, handbook merges #117/#132–#143, splash #183), and the open-PR state (#145, #146, #147, #177).
- **Files:** `.blueprints/CURRENT_STATE.md` only.
- **What "fixed" looks like:** latest dated entry is Dec 2026 and names the current head + open PRs.
- **Acceptance:** every SHA/PR number cited is verified live (re-check at build time — the head will have moved); no other file touched.
- **Must NOT touch:** anything under `docs/` (landing scope); AGENTS.md (separate item R18).

### R18 — TG-8: correct the AGENTS.md toolchain line

- **What to build:** one-line correction at `AGENTS.md:103` — replace "`AGP 9.0.1 / KGP 2.3.20 / Gradle 9.1.0` are at ceiling" with the actual AGP 9.1.1 / KGP 2.4.20 (verify against `android/settings.gradle.kts:22,24` at build time).
- **Files:** `AGENTS.md` only.
- **Acceptance:** the line matches the live Gradle file; nothing else changed.
- **Must NOT touch:** any other AGENTS.md section; any build file.

### R19 — T4C benchmark residual: startup-time benchmark

- **What to build:** add a startup-time benchmark to the existing harness (`test/benchmark_test.dart` — 4 benchmarks today, no startup-time one, per audit #7).
- **Files:** `test/benchmark_test.dart` only (test-only).
- **What "fixed" looks like:** the harness measures startup time alongside the existing frame-record / EQ-gain / cosine / sentinel-JSON benchmarks.
- **Acceptance:** benchmark runs in CI; numbers are recorded (not asserted against an unmeasured threshold — record the baseline, don't invent one).
- **Must NOT touch:** production code; the existing 4 benchmarks' behaviour.

## §3 — BLOCKED / DECISION-GATED list (cannot be built from the VM)

| ID | Reason | What unblocks it |
|---|---|---|
| T3-MAJ1 | Glenn decision D1/D2: "Build the ThumbnailRepository? Migrate legacy ExifInterface → AndroidX 1.4.2?" (spec §11). Top pending item once decided. | Glenn's D1/D2 call. Then build per PR-T3A (new `ThumbnailRepository.kt`, `StorageBridge.kt:350-366,506-540`, `ExifOrientation.kt`, `storage_client.dart:142,166` 256→512, cache keys, `CancellationSignal`, lint/test rule). |
| S6py | PR-M blocked: `spider.py`/`updater.py` under an execution-risk flag. Never opened in this ledger. | Glenn's call / laptop route (spec §6: verify the T1n fix still applies at the new head, answer the #99 `ERROR: Bad state:` question, build PR-M). |
| N1 | Glenn decision: PKCE + Custom Tabs + verified `https` App Link, AND a pCloud console redirect-URI update for Glenn's user-owned client ID. | Glenn's call + pCloud app-registration change. Plan PR-SEC4-C. |
| N2 | Glenn decision: whether the vault needs a Class 3 biometric gate at all. | Glenn's call. Plan PR-SEC4-D. Do not build without it. |
| N4, C1–C4, C5–C8 | Workflow-scope: token lacks `workflow` scope; `.github/workflows/*` cannot be pushed from this VM. Covers tag pins, M7, `concurrency:`, `paths:`, `timeout-minutes`, `workflow_dispatch`, STEP_SUMMARY/failure artifacts, readelf 16 KB gate, secret/SBOM/manifest gates, gitleaks step. | Glenn applies via browser/laptop (M7 patch at `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch`, 636 bytes — re-check vs new main; PR-SEC4-E bundle). C4 additionally needs Glenn's SHA-vs-tag call (+ Dependabot if SHAs adopted). |
| N5 / T4-16KB | Workflow-scope (readelf gate half). Code half (TG-2 flags) is VM-doable — see R14. | Glenn applies the readelf gate (parse EVERY `PT_LOAD` `p_align` on the debug APK's `.so` files, assert `0x4000` or multiple). |
| N6 | Workflow-scope: the license-gate workflow file never landed. Policy + checker + waivers exist; the gate has never run. | Glenn applies `.github/workflows/license-sbom-gate.yml` (draft in PR-OSS5-A body, resolved SHAs D11). When applied, pass `--sbom sbom.cdx.json` to the checker for the strict stale-waiver check (plan draft omits it). |
| T4-JSON | Glenn decision PR-N: Drift vs JSON (whole-file rewrite per mutation; O(n·256) vector query). | Glenn's PR-N call. Audit #7 records shapes only; do not silently rewrite. |
| T2-m2 (bundling limb) | Glenn decision D-T2-3: media bundling in backups vs labelling "indexes only" (label done). | Glenn's D-T2-3 call. |
| T2-m6 | Glenn decision D-T2-1: D2D posture (exclude-everything vs document the split). | Glenn's D-T2-1 call. |
| T2-i1 | Glenn decision D-T2-2: Argon2id (Bouncy Castle vs libsodium JNI + Moto G 64 MiB measurement) vs PBKDF2-600k floor (built). | Glenn's D-T2-2 call + device measurement. |
| T3-M3 (disk-check limb) | Glenn decision D5: disk-space rule 2× vs 1.5×. Range-resume half is VM-doable — see R7. | Glenn's D5 call. |
| TG-5 | Device-only: needs a real Moto G run + committed `docs/qa/runs/<date>_<sha>.json`. Also the first measured run for T4Q-M2. | Moto G run (Glenn-side), recorded in the D15 shape. |
| TG-10 | External package: the FFmpegKit build hook lives in published `ffmpeg_kit_extended_flutter 0.6.2`, not this repo. | Fork/patch of the package or upstream fix; not a repo PR. |
| C9 | Glenn decision: release practice (`release.yml`, tags, `SHA256SUMS`) — only when Glenn wants a tagged release. | Glenn's call. |
| OQ1 (default version) | Glenn decision: default fresh-tag ID3v2 version (v2.3 vs v2.4). Version preservation + `setDefaultId3v2Version` already built (#179). | Glenn picks the default. |
| T4-blur (numbers limb) | Device-only: Moto G before/after numbers via the Doctor baseline + RESET procedure. Harness already built (#163). | Moto G run (Glenn-side). |
| T4C-2 (native limb) | Native `MainActivity.onTrimMemory` still forwards only to `embeddingBridge` (`:141-144`); widening the native leg is a small native change but its acceptance is device-measured — bundle with the next native-touching PR or a Moto G leg, not a standalone VM PR. | Builder's call at the next native PR; device measurement for acceptance. |
| TG-9 (license-terms limb) | Glenn decision IF the ACRCloud evaluation-license terms restrict redistribution. The flavor itself is VM-doable — see R15. | Record the terms verbatim; Glenn decides if restrictive. |

## §4 — Counts

Unique findings rows in §1 (TG-3 counted once, under T2-M1; audit #6's 0 findings and the OQ open questions excluded):

| Bucket | Count | IDs |
|---|---|---|
| FIXED | 32 | #4 majors 6 (T4-M1, T4-M2, T4-M3, T6-M1, T6-M2, T6-M3); #4 minors 11 (S12, S13r, S14r, N3, T5-Q8R, T6-m2, T4C-1, T4C-3, T4C-4, T4C-5, T4C-6); #5 majors 4 (T2-M2, T2-M3, T4Q-M1, T4Q-M2); #5 minors 5 (T2-m1, T2-m3, T2-m4, T4Q-m1, T4Q-m2); #3 Q2, Q10; T7-R1–R4 (4). Note: audit #7 counted 12 fixed #4 minors; this ledger moves onTrimMemory (T4C-2) to PARTIAL because the native `MainActivity.onTrimMemory` leg is still EmbeddingGemma-only. |
| PARTIAL | 9 | T4C-2 (onTrimMemory native leg), T4-blur (device numbers), N6 (gate workflow), T2-M1 (boot hook), T2-m2 (bundling), T2-m5 (widget shell), T4Q-m3 (`detached` branch), TG-1 (revision pin), T3-M9 (converters unwired) |
| STILL OPEN (VM-doable) | 14 | T3-M1, T3-M2, T3-M3, T3-M4, T3-M5, T3-M6, T3-M7, T3-M8, T6-m1, T6-m3, TG-2, TG-7, TG-8, TG-9 |
| BLOCKED / DECISION-GATED | 21 | T3-MAJ1, S6py, N1, N2, N4, N5, T4-16KB, T4-JSON, T2-m6, T2-i1, C1, C2, C3, C4, C5, C6, C7, C8, C9, TG-5, TG-10 |
| OUT OF SCOPE (landing in progress) | 2 rows | TG-4, TG-6 (+ PRs #145, #146, #147, #177 and paths `docs/handbooks/`, `docs/decisions/`, `docs/state/`, `docs/REPO_STATE.md`) |

**Clean recount (audited against the §1 tables row by row):**
- #4 majors (7): FIXED 6, BLOCKED 1 (T3-MAJ1).
- #4 minors (32): FIXED 11 (S12, S13r, S14r, N3, T5-Q8R, T6-m2, T4C-1, T4C-3, T4C-4, T4C-5, T4C-6), PARTIAL 3 (T4C-2, T4-blur, N6), OPEN 10 (T3-M1–M8, T6-m1, T6-m3), BLOCKED 7 (S6py, N1, N2, N4, N5, T4-16KB, T4-JSON), PARTIAL-moved T3-M9 counted under PARTIAL below — T3-M9 is one of the 32, so: FIXED 11 + PARTIAL 4 (T4C-2, T4-blur, N6, T3-M9) + OPEN 10 + BLOCKED 7 = 32. ✓
- #5 majors (5): FIXED 4, PARTIAL 1 (T2-M1).
- #5 minors+info (10): FIXED 5, PARTIAL 3 (T2-m2, T2-m5, T4Q-m3), BLOCKED 2 (T2-m6, T2-i1).
- #3 carried (11): FIXED 2 (Q2, Q10), BLOCKED 9 (C1–C9).
- #7 regressions (4): FIXED 4.
- New TG rows (7): PARTIAL 1 (TG-1), OPEN 4 (TG-2, TG-7, TG-8, TG-9), BLOCKED 2 (TG-5, TG-10). (TG-3 is T2-M1's duplicate; TG-4/TG-6 are the 2 out-of-scope rows.)
- **Totals: FIXED 6+11+4+5+2+4 = 32; PARTIAL 4+1+3+1 = 9; OPEN 10+4 = 14; BLOCKED 1+7+2+9+2 = 21; OUT OF SCOPE 2. 32+9+14+21 = 76 unique rows; +2 out-of-scope = 78 ledger entries.**
- One shared fix: T6-m3 is the same gap as T3-M4 (filed from two lenses) — 76 rows, 75 unique gaps.

**Reconciliation verdict: NOT RECONCILED.** 32 fixed, 9 partial, 14 VM-doable open, 21 blocked/decision-gated, 2 out of scope. The single remaining Stream B major (T3-MAJ1) is decision-gated (D1/D2); there are no remaining VM-doable majors — the highest-value VM work is now the T2-M1 boot hook (R1) and the T3 media minors (R2–R11).

## §5 — What the ledger could NOT verify (limits + gaps)

1. **GitHub code-search API rate-limited mid-run** (403, 2026-12-08 07:47 UTC, user ID 85476477) after the first 13 queries. Searches completed before the limit: ThumbnailRepository, recoverRetainedJournal, job_id, VOICE_RECOGNITION, Silero, max-page-size, fstack-protector, productFlavors, BiometricPrompt, setUserAuthenticationRequired, response_type=code, CancellationSignal, argon, GGUF paths. Everything after that was verified by direct blob reads instead (no search needed). Consequence: the "zero hits repo-wide" claims for N2 (biometrics), T3-M7 (VAD), TG-9 (flavors), N5/TG-2 (max-page-size) rest on the pre-limit search + targeted blob reads, not a fresh repo-wide grep. The GGUF lowercase-`documents` check covers only the 5 GGUF-adjacent files read directly, not a repo-wide grep.
2. **No Dart/Flutter execution from this ledger run:** no `flutter analyze`, no `flutter test`, no builds — read-only API verification only. Test counts (e.g. 20/20 Ghost eval, 131/131 Ghost suites) are as reported in merged PR bodies, not re-run. CI is the adjudicator.
3. **No device verification:** all Moto G legs (T7-R2 device check, T4-blur numbers, TG-5 first measured run, T4Q-M1/M2 device acceptance, T3-M6 effect, T2 backup device legs) are unverifyable from the VM and recorded as owed, not claimed.
4. **Audit #7 fixed items re-verified by file-list + spot-check, not full re-read:** for items fixed at `94d604e` (S12, S13r, S14r, T4-M1/M2/M3, T6-M1, T2-M2/M3, T4Q-M1/M2, T2-m1/m3/m4, T4Q-m1/m2, T5-Q8R), I confirmed (a) the fixing files still exist in the live tree, (b) no wave PR (#171–#183) file list touches them — except #173 (backup files, re-verified live for the manifest) and #175/#179/#181/#183 (checked for the specific overlap: ghost error codes, Id3Tagger version, ReplayGain status, MainActivity tapjacking guards — all hold). I did not re-read every fixed file in full.
5. **No execution-risk flag tripped** on any action in this run. All verification was `gh api` reads + local file reads; no `git fetch`/`clone`/`checkout` was attempted.
6. **Line numbers are on `e81b487`.** If the landing coordinator merges #145/#146 before builders start, re-verify the head — docs merges don't touch code files, but the head SHA will move.
---
## Addendum — living-repo placement, 8 Dec 2026 (~08:30 CST)

Placed on main at `docs/state/reconciliation-ledger-2026-12-08.md` (this
file, verbatim above this addendum). Post-ledger outcomes, verified live:

- #186 merged `af27268` (CURRENT_STATE refresh TG-7, AGENTS toolchain
  TG-8, startup-time benchmark T4C; fix: missing
  `package:flutter/widgets.dart` import for `SizedBox.shrink()`).
- #188 merged `f827786` (llamadart GGUF fd-load, MIT; fix: removed
  redundant cast at `test/llamadart_contract_test.dart:67`).
- #192 merged `688fef6` (FFmpeg watchdog + faststart).
- #195 merged `7064be2` (transcription sidecars + Whisper Range-resume).
- #196 chain refresh merged `3aed906` (plan/sentinel.md restored, CHAIN.md
  + both REPO_STATEs refreshed to `cf43e4b7`; both chain trees identical,
  16 files).
- #190 still OPEN, draft, device-gated — CI 3/3 green on head `25ddd56`,
  mergeable clean; Moto G EXIF 6/8 check required before merge.
- Main `f827786`; 1 open PR (#190). Harness cleaned: 33 dead worktrees
  removed (~23 GB freed); main clone frozen at `5f90028`.

## Worktree verdicts, 8 Dec 2026 (read-only status/diff vs main `f827786`)

All 12 retained worktrees checked blob-by-blob against main. 11 hold zero
content not on main. Verdicts:

- t7r1-fix: DUPLICATE — 3 modified files blob-identical to main (#167).
- t7r2-fix: STALE DUPLICATE — `tab_workbench.dart` differs from main, but
  the worktree copy is the original T7-R2 fix; main carries the same fix
  plus the later #181 status-code refactor and #195 LRC/VTT sidecars.
  Untracked `test/workbench_replaygain_write_test.dart` is the original
  bool-based T7-R2 test; main carries the updated int-status version
  from #181. No unique content.
- t7r3-fix: DUPLICATE — file + untracked test blob-identical to main (#169).
- t7r4-fix: DUPLICATE — both files blob-identical to main (#170).
- wt-applogic, wt-buildcfg, wt-ffmpeg, wt-native, wt-r1, wt-tests,
  wt-transcribe: DUPLICATE (all files hash-match main; wt-ffmpeg's
  `ffmpeg_executor.dart` differs only by position of the same 9-line
  `sessionRunner` block; wt-transcribe's untracked test hash-matches main).
- wt-docsbench: COMMENT-ONLY DELTA — `test/benchmark_test.dart` differs
  from main only in the comment above
  `await tester.pumpWidget(const SizedBox.shrink());` (identical code).
  The merged version (main `1d12529f`, 6-line comment) is canonical; the
  worktree's 9-line wording is preserved verbatim below. No archive
  branch was created for a comment rewording.

### wt-docsbench comment delta (verbatim)

Worktree version (`wt-docsbench`, blob `9259a988`), replacing main's 6-line
comment (blob `1d12529f`):

    // Settle the splash boot sequence before the test ends: _bootSequence
    // arms a 400 ms delayed step, then re-arms further delays (500 ms,
    // 400 ms, 800 ms) as it advances, so flushing only the first timer
    // would leave the next one pending and trip the post-test timer
    // invariant. Pump the app out of the tree first so the final
    // navigation step is skipped via the mounted guard and MainShell (with
    // its own timers) never mounts, then advance fake time past the whole
    // 2.1 s chain. The measurement above is already stopped and printed,
    // so this changes no assertion.
