# Sovereign Tagger — Audit #7, Track 2: Audit #4 Re-Verification

**Track:** 2 (Audit #4 re-verify) · **Head verified:** `94d604e` — `test(audit4): Ghost golden tool-selection eval + stable error shape (T6-M1/T6-m2) (#166)`, 2026-12-06T21:30:04Z · **Baseline:** audit #4 against `de0942a`, NOT RECONCILED — 7 MAJOR, 32 MINOR, 0 blockers · **Date:** 6 Dec 2026 ~21:19–21:45 CST · **Method:** read-only; GitHub API blob/tree/PR reads only (no branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees; no `spider.py`/`updater.py` opened — PR-M block observed). No execution-risk flag tripped on this track. No Flutter/Dart toolchain run from this VM (no checkout at `94d604e` exists) — CI is the adjudicator for the Dart suite and `flutter analyze`.

## Verdict: NOT RECONCILED — do not green-light

- **Majors: 4 FIXED, 3 STILL OPEN** (of 7). **Minors: 12 FIXED, 1 PARTIAL, 1 present-but-deferred-to-Track-3, 18 STILL OPEN** (of 32).
- Fixed majors: T4-M1, T4-M2, T4-M3, T6-M1. Still-open majors: T3-MAJ1, T6-M2, T6-M3 — all three are Stream B's unbuilt wave (blocked, 0 PRs built).
- **Regressions found: none.** Every merged fix was verified hunk-by-hunk against its plan body's acceptance criteria; no merged fix broke a previously-holding behavior and no new defect was introduced by a merge.
- CI on head `94d604e`: 3/3 check-runs success (Android debug android-arm64, Android debug android-x64, build). Zero open code PRs (open PRs are docs-only: #117, #132–#147).

## Head and merge state (verified via API)

| PR | Title (short) | Merged | Merge SHA |
|---|---|---|---|
| #148 | WebView session end + tapjacking guards (S12, N3) | 2026-12-06T17:50:26Z | 39a5242 |
| #149 | License & SBOM gate with GPL carve-out (OSS5-A, Track 3's) | 2026-12-06T16:45:58Z | c381d50 |
| #155 | Correct widened S13 XOR-doc residual (DOC5-A, Track 3's) | merged | — |
| #156 | Surface boot-sweep failures in Doctor (S14) | 2026-12-06T18:13:52Z | 2116919 |
| #162 | Frame telemetry + golden tests (T4-M1, T4-M2) | 2026-12-06T19:31:38Z | 00d57e2 |
| #163 | RepaintBoundary around workbench wave + frame-baseline reset (T4-M3) | 2026-12-06T20:02:04Z | fc5699c |
| #164 | Perf hygiene — EQ batch, shared executor, trim, test timeouts, benchmarks (T4C) | 2026-12-06T20:50:24Z | ed6b19c |
| #165 | Clamp search limit to 1–50 at the bridge (T5-Q8R) | 2026-12-06T21:00:54Z | c45fb35 |
| #166 | Ghost golden tool-selection eval + stable error shape (T6-M1/T6-m2) | 2026-12-06T21:30:05Z | 94d604e |

All file:line evidence below is at `94d604e`, read via the contents API (copies kept at `~/workspace/tagger-prs/audit7/evidence/94d604e/`), unless marked as PR-body evidence.

---

## §1 — Majors

### T4-M1 (MAJOR, UI/perf) — FIXED

`lib/core/frame_telemetry.dart` (new, #162) collects `FrameTiming` via `SchedulerBinding.instance.addTimingsCallback(_onTimings)`, 16 ms jank budget, per-surface stats (frames / jank / avg / worst) with `summary()` and `reset()`. Wiring verified: `lib/main.dart:27` `FrameTelemetry.instance.start()`; `lib/screens/main_shell.dart:1177,1220` `setSurfaceForTab(...)` on tab change; `lib/screens/photos_screen.dart:83` `setSurface('photos')` (and `:89` back to `'library'`). Doctor surfacing verified: `lib/screens/settings_screen.dart:2387` — `"Frame baseline (since boot):\n${FrameTelemetry.instance.summary()}"` in the Doctor output, plus a `RESET FRAME BASELINE` button at `:2351–2359` calling `FrameTelemetry.instance.reset()`. Unit tests: `test/frame_telemetry_test.dart` (7 tests). Acceptance was "a measured frame-time baseline exists in Doctor" — present. Device leg (Moto G frame profile) still owed, Glenn-side.

### T4-M2 (MAJOR, UI/perf) — FIXED

Golden tests exist: `test/widget_goldens_test.dart` — 4 `testWidgets` (workbench wave view, Photos grid tile, Library row, Doctor screen), each asserting via `matchesGoldenFile`. Checked-in goldens verified present in the tree at `94d604e` with non-trivial sizes: `test/goldens/pcm_wave_view.png` (6,117 B), `photos_grid.png` (3,697 B), `library_row.png` (11,104 B), `doctor_screen.png` (11,175 B). PR #162's body records local verification: `flutter test test/frame_telemetry_test.dart test/widget_goldens_test.dart` 11/11 passed without `--update-goldens`, and a deliberate one-bar regression failed the wave golden with a 0.08% / 386 px diff, then reverted. CI green on the merge head. Caveat (recorded in the PR body, not a failure): goldens were generated with local Flutter 3.47.7 while CI runs a newer stable channel — if CI's golden comparison ever fails on rendering drift alone, regenerate on CI's Flutter version.

### T4-M3 (MAJOR, UI/perf) — FIXED

The inline `_PcmWavePainter` `CustomPaint` at `tab_workbench.dart:1880` (audit #4) is gone. `lib/tabs/tab_workbench.dart:1856` now renders `child: PcmWaveView(_waveBars)`, and `lib/widgets/pcm_wave_view.dart` wraps the `CustomPaint` in a `RepaintBoundary` (`RepaintBoundary(child: CustomPaint(... painter: PcmWavePainter(bars)))`). `lib/widgets/pcm_wave_painter.dart:8` holds `class PcmWavePainter extends CustomPainter`. `test/workbench_render_test.dart` asserts the `CustomPaint` descendant of `PcmWaveView` has a `RepaintBoundary` ancestor. Device leg (repaint-rainbow / frame profile proving amp-meter ticks repaint only the wave region) still owed, Glenn-side.

### T6-M1 (MAJOR, MCP/Ghost) — FIXED

`test/ghost_tool_eval_test.dart` (new, #166): 12 intent fixtures in group `'golden tool selection (12 intents)'` — grabSearch, grabDownload, grabThenForge, forgeExtractMetadata, forgeFindLyrics, forgeAcrIdentify, forgeFullAuto, workbenchWhisper, workbenchReplayGain, playSemanticVibe, inspectMedia, auditLossless — each asserting the selected tool call + arguments against a canned `EvalGhostWorld`. Plus 2 deliberate mis-route tests (`'a grabber download must not reach the forge'`, `'a lyrics request must not open the workbench'`). Runs in CI via `dart.yml`'s `flutter test --no-pub` (all `*_test.dart`). PR #166 body: `flutter test test/ghost_tool_eval_test.dart` 20/20 locally; eval + 5 neighbouring Ghost suites 131/131.

### T3-MAJ1 (MAJOR, media) — STILL OPEN

No `ThumbnailRepository` exists (zero hits in the `94d604e` tree). `android/app/src/main/kotlin/com/sovereigntagger/StorageBridge.kt`:

- `loadPhotoThumbnail` `:353–369`: raw `contentResolver.loadThumbnail(uri, Size(edge, edge), null)` at `:359` (null `CancellationSignal`, bare `catch (_: Exception) {}` at `:360`); fallback `:363` `decodeSampled(uri, edge)?.let { applyExifRotation(uri, it) }` — rotation on the fallback leg only.
- `loadArtwork` `:509–544`: raw `loadThumbnail` at `:515`; MMR fallback `retriever.embeddedPicture` at `:522–531` decoded and scaled with **no rotation on either leg** (no `applyExifRotation` call anywhere in the function).
- Zero `CancellationSignal` hits in the file. `lib/core/storage_client.dart:142,166` still default `size = 256` (not the book's 512). No `(uri, dateModified, size)` cache keying. Zero thumbnail tests.

**Corrections to the Stream B blocked file (both were artifacts of its stale `fix/audit2-m4-base` checkout, re-verified on main):** (1) `ExifOrientation.kt` **does** exist at `94d604e` (`android/app/src/main/kotlin/com/sovereigntagger/ExifOrientation.kt`, legacy `import android.media.ExifInterface`, `ExifOrientation.transformFor` mapping) — so the plan body's "legacy ExifInterface in exactly two files" premise holds on main. (2) `loadPhotoThumbnail` **does** rotate on the fallback leg at `94d604e` (`:363`) — the plan-body premise holds on main; Stream B's "no rotation on either leg" does not.

### T6-M2 (MAJOR, MCP/Ghost) — STILL OPEN

No read/idle timeout on any model download — only `connectionTimeout`:

- `lib/core/whisper_model.dart:68`: `HttpClient()..connectionTimeout = const Duration(seconds: 20)`; the chunk loop `await for (final chunk in response)` is unbounded.
- `lib/core/whistle_model.dart:61`: `connectionTimeout = 25s`; same unbounded `await for` loop; the `.timeout(25s)` hits found elsewhere in the file search belong to `embedding_service.dart` method-channel calls, not to this download.
- `lib/core/embedding_model.dart:366`: `connectionTimeout = 30s`; `_downloadSingleFile` `:387` `await for (final chunk in resp)` unbounded.
- `lib/core/cloud_pcloud.dart`: `_call` sets `connectionTimeout = 30s` (audit #4's pCloud limb, unchanged).

A stalled transfer after connect still hangs forever on all three model paths.

### T6-M3 (MAJOR, MCP/Ghost) — STILL OPEN

`lib/core/speech_to_text.dart`: `transcribeToSrt` at `:193` still returns `Future<String>` (the `.srt` path) — synchronous in-flight call, no `job_id`, no status query, no cancel-by-id. Zero `job_id`/`jobId` hits in the file. `cancel()` (`:169`) only cancels the in-flight job via `FFmpegExecutor.cancelCurrent` with the description handle — there is no job handle to query or resume. B1's last limb (besides the unbundled-model decision) remains open.

---

## §2 — Minors

### S12 (security, re-filed) — FIXED (code; device leg still owed)

`lib/screens/tagger_web_screen.dart` (#148):

- `dispose()` override at `:43–45`: `unawaited(_clearWebViewSession(_controller)); super.dispose();` — `_clearWebViewSession` (`:47–57`) does `await controller.clearCache()` + `await WebViewCookieManager().clearCookies()`.
- `onPageStarted` (`:90–93`) and `onPageFinished` (`:110–113`) now re-validate via `_isApprovedHost(uri)`; on mismatch they set the blocked error state (`'This website is not an approved in-app source.'`) and null the controller (`_controller = null`), so the off-allowlist page is not displayed. Initial `_isApprovedHost(widget.uri)` check still present in `_load` (`:75`).
- Device acceptance still owed (Glenn-side): Genius page → close → reopen shows no persisted session; 302 to off-allowlist host is blocked.

### S13r (security residual) — FIXED (by DOC5-A #155, not by SEC4-A)

SEC4-A (#148) did **not** touch the doc (its file list is only the manifest, `MainActivity.kt`, `tagger_web_screen.dart`). The residual is nevertheless fixed at `94d604e` by `docs(audit5): correct widened S13 XOR-doc residual (DOC5-A) (#155)`. `.opencode/agents/sovereign-library-widget.md:87` now reads `Backup/Restore (SOV2 AES-256-GCM encrypted JSON)` and `:107` reads `SOV2 AES-256-GCM encryption (same as config export; legacy XOR `0x53` removed in PR-L)` — the XOR is mentioned only as removed. No live-code `0x53` claim remains in the file.

### S14r (security residual) — FIXED

`lib/core/secret_store.dart` (#156): `migrateLegacyTokens` now returns `({List<String> migrated, Map<String, String> failed})` — per-key failures collected into `failed[key] = e.toString()` (the `debugPrint` line remains only as a debug aid). Persistent state: `bootSweepFailurePrefsKey = 'secret_store_boot_sweep_failed_keys'` with `recordBootSweepFailures` / `bootSweepFailures`. `lib/main.dart:32–38`: `final sweep = await SecretStore.migrateLegacyTokens(prefs); … await SecretStore.recordBootSweepFailures(prefs, sweep.failed.keys.toList());` Success path unchanged (migrated count still `debugPrint`ed). Doctor surfacing: `lib/screens/settings_screen.dart:1150–1165` (`_runDoctor`) injects the `secret_store_boot_sweep_failed` hit from the persisted key list when the log-signature hit is absent; `doctor.py:51–58` registry entry updated to describe the persistent-state mechanism. Tests: `test/secret_store_migration_test.dart` (incl. vault-failure-retains-legacy-copy), `test/doctor_state_test.dart`, `test/python/test_doctor_registry.py`. Device leg (force a migration failure, confirm Doctor shows it) still owed, Glenn-side.

### S6py (security, Python `spider.py:_get`) — STILL OPEN (blocked, not verified by opening)

`spider.py`/`updater.py` were **not** opened on this track (PR-M block). No merged PR in #148–#166 touched either file (verified from the per-PR file lists). The finding therefore stands as open by non-touch; its content was not re-verified.

### N1 (security, pCloud implicit OAuth) — STILL OPEN

`lib/core/cloud_pcloud.dart` unchanged: `:24` `static const String _tokenFlow = 'token'`; `buildAuthorizeUrl()` `:45–52` sends `response_type: token`; `parseAuthRedirect` `:57–76` parses the token from the URL fragment of the `sovereigntagger://pcloud` redirect. No PKCE, no Custom Tabs, no verified App Link. Glenn-side dependency (pCloud console redirect-URI change) still outstanding.

### N2 (security, Keystore user-auth binding) — STILL OPEN

Zero `BiometricPrompt` / `setUserAuthenticationRequired` hits repo-wide (code search, 0 results). `StorageBridge.kt` key generation has no `setUserAuthenticationParameters` / `setInvalidatedByBiometricEnrollment`. Glenn's call (whether the vault needs a Class 3 gate) still outstanding; not built.

### N3 (security, tapjacking) — FIXED (code; device leg still owed)

`android/app/src/main/kotlin/com/sovereigntagger/MainActivity.kt:93–97` (`onCreate`): `if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) { window.setHideOverlayWindows(true) }` + `window.decorView.filterTouchesWhenObscured = true`. `android/app/src/main/AndroidManifest.xml:24`: `<uses-permission android:name="android.permission.HIDE_OVERLAY_WINDOWS" />`. Device acceptance still owed (Glenn-side): overlay app cannot tap through on the backup-passphrase screen. Also in #148: `requestLegacyExternalStorage` is gone from the manifest (0 hits — was `AndroidManifest.xml:30` at audit #4).

### N4 (security, CI gates) — STILL OPEN

`.github/workflows/dart.yml` at `94d604e` still: tag pins only (`actions/checkout@v4`, `subosito/flutter-action@v2`); `pull_request: branches: [main]` (M7 still open — the patch at `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` remains unapplied); no `paths:` / `concurrency:`; no gitleaks / semgrep / Trivy / SBOM / manifest-gate / `apksigner` steps. `.github/workflows/android-native.yml` still has `paths:` + `concurrency:` + the unsigned-release-fails-closed step, but no secret/SBOM/manifest gates. Workflow edits remain Glenn-applies (token-blocked from this VM).

### N5 (security, 16 KB readelf gate) — STILL OPEN

No readelf gate in either workflow. `android-native.yml` has an "Inspect packaged ABI and native libraries" step that lists `lib/<abi>/` entries and SHA-256s the APK, but asserts nothing about `PT_LOAD` `p_align` — FFmpegKit AAR `.so` alignment remains unverified. Same gap as the T4 16 KB minor (one gate fixes both).

### N6 (security, OSS Pack 9 gate) — GATE PRESENT (Track 3's to judge)

Per the brief, not duplicated — recorded only: the gate exists at `94d604e` via #149 (`feat(audit5): license & SBOM gate with GPL carve-out (OSS5-A)`, merged 2026-12-06T16:45:58Z): `.license-waivers.json`, `tools/check_license_waivers.py`, `test/python/test_check_license_waivers.py`, `LICENSES.md`. It runs in CI through `dart.yml`'s `python3 -m unittest discover -s test/python -p 'test_*.py'` step. Whether the carve-out tiers and Trivy C3 handling are correct is Track 3's verdict.

### T3-M1 (media, faststart on copy paths) — STILL OPEN

`lib/workbench/video_dsp_builders.dart` at `94d604e`, all four copy branches still flag-free:

- `buildClipVideoArgs` (`-c copy`, both branches, `:124,126` in audit #4 numbering) — no `-movflags +faststart`.
- Mute Video: `'-y -i "…" -map 0:v:0 -c:v copy "…"'` — no flag.
- Extract Audio to M4A: `'-y -i "…" -vn -c:a aac -b:a 256k "…"'` — no flag.
- Mux Video + Audio: `'-c:v copy … -shortest "…"'` — no flag.
- Re-encode path still holds: `buildVideoCodecArgs('mp4')` includes `-movflags +faststart`; mkv default branch correctly flag-free.

### T3-M2 (media, cover-art cap) — STILL OPEN

`android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt`: `writeArtwork` (`:86`) sniffs mime + reads dims (`imageSize`) and writes the bytes as-is via `setField` / `createArtworkField` / `MetadataBlockDataPicture` — no downscale, no byte cap anywhere in the file (zero hits for `createScaledBitmap`, `BitmapFactory`, `compress`, `1000`, or a 300 KB cap). Dart `_setCover` unchanged (not in any merged PR's file list).

### T3-M3 (media, Whisper download resume / disk check) — STILL OPEN

`lib/core/whisper_model.dart` (`:62–107` in audit #4 numbering, same shape at `94d604e`): single GET, `statusCode != 200` throws, no `Range` header; `.part` is deleted on cancel **and** on failure (both `catch` branches delete it); zero free-space hits in the file or in the `_downloadWhisper` path. What is built (unchanged): SHA-256 + atomic rename, model still FP32 `base.en`, 147,964,211 B, SHA `a03779c8…`. Note: a `getFreeSpaceBytes` bridge exists (`StorageBridge.kt:1296`) and `settings_screen.dart:361–374,674–687` uses it — but only for **backup export** free-space preflight, not for the Whisper download. D5 (2x vs 1.5x) still Glenn's call.

### T3-M4 / T6-m3 (media + MCP, Dart FFmpeg wall-clock timeout) — STILL OPEN (one gap, two IDs)

`lib/core/ffmpeg_executor.dart`: `_drain` (`:54–123` in audit #4 numbering) still `await session.executeAsync(...)` with no timeout or watchdog; `durationMs` remains progress-only (statistics callback). The serialized single-flight queue is intact, so one hung native job still head-of-line blocks every later job including Whisper. The 300 s timeout still exists only in the Python bridge (FF4).

### T3-M5 (media, abort-latency + PCM-MD5 tests) — STILL OPEN

Zero hits for abort-latency / MD5-invariance tests (`search/code` for `abort-latency`/`abort_latency`: 0; no test file in the tree matches). Existing cancellation tests still cover pre-launch only: `test/workbench_queue_test.dart:615` (cancellation at duration probe) and `:862` (scoped cancellation during `beforeExecuteHook`); `test/ffmpeg_prelaunch_cancellation_test.dart` unchanged. No in-flight `cancelCurrent` <500 ms test; no PCM-MD5 invariance test. Harness choice (JVM vs instrumentation) still unsettled — part of unbuilt PR-T3C.

### T3-M6 (media, MIC vs VOICE_RECOGNITION) — STILL OPEN

`android/app/src/main/kotlin/com/sovereigntagger/PcmRecorderBridge.kt:56`: `AudioRecord(MediaRecorder.AudioSource.MIC, sampleRate, channelConfig, audioFormat, bufferSize)` — still `MIC`. Sample rate still correct (16 kHz mono). One-word change, device-verifiable only.

### T3-M7 (media, VAD/Silero gating) — STILL OPEN

Zero `Silero` hits repo-wide. The only 2 `VAD` hits are docs (`.blueprints/ROADMAP.md`, `.blueprints/GHOSTBRAIN_V2_BLUEPRINT.md`). Defence remains post-hoc only: `lib/core/speech_to_text.dart:255–283` (`_silencePhrases`, `isLikelyHallucination`). No pre-model energy/VAD gate.

### T3-M8 (media, batch resume persistence) — STILL OPEN

`lib/tabs/tab_pipeline.dart`: the queue is still an in-memory `List<BatchItem>` in widget state (`final List<BatchItem> _queue = []`, `:44–47` in audit #4 numbering); zero `SharedPreferences` / SQLite / Drift / persistence hits in the file. A cancel or phone call mid-batch still loses per-track progress.

### T3-M9 (media, LRC export) — STILL OPEN

`lib/core/speech_to_text.dart:177–191`: `transcribe()` still deletes the `.srt` in `finally` (`:188` `if (srt.existsSync()) await srt.delete();`) after `srtToPlainText` strips all timing. No `.lrc`/`.srt` sidecar is kept. LRC remains import-only (`dart_spider.dart:522–589` lrclib fetch).

### T4 minors (9)

| # | Minor | Verdict | Evidence at 94d604e |
|---|---|---|---|
| 1 | No 16 KB ELF gate in CI | **STILL OPEN** | Same gap as N5 — no readelf/`p_align` step in either workflow (see N5). Glenn applies. |
| 2 | JSON-path costs (whole-file rewrite, O(n) `byUri`, O(n·256) vector query) | **STILL OPEN** | Measured only, no code: `test/benchmark_test.dart` measures the sentinel JSON encode/decode + linear `byUri` scan and prints the baseline; no store rewrite happened — zero `drift` hits in the tree, and #164's file list touches no Sentinel/Ghost memory store (only an additive `GhostBrain.releaseCaches`). The rewrite decision is still PR-N, Glenn's call. |
| 3 | Analyze runs `--no-fatal-infos` | **CLOSED BY DECISION** | `dart.yml` still runs `flutter analyze --no-pub --no-fatal-infos`. PR #164's body records the decision explicitly: "**`--no-fatal-infos` decision: KEEP** — 7 info-level issues remain (all pre-existing, in files this stream does not own); dropping the flag would fail CI until every info is fixed, which is a separate triage, not this PR. The audit's footnote about a `deprecated_member_use` at `whisper_download_test.dart:11` could NOT be confirmed — line 11 is `import 'package:crypto/crypto.dart';`. Glenn confirms." |
| 4 | No benchmark harness | **FIXED** | `test/benchmark_test.dart` (new, #164): 4 benchmarks with `T4C BENCHMARK BASELINE` debug output — frame-record 20k, EQ-gain validation 5k, 256-dim cosine 10k, sentinel JSON 500 encode/decode + `byUri` scan — each asserting `<5000 ms`. Runs in CI via `flutter test --no-pub`. Note: no startup-time benchmark (the plan listed frame-time / startup-time / op-latency); the harness covers frame-record, EQ, cosine, and JSON op-latency only. |
| 5 | `onTrimMemory` covers EmbeddingGemma only | **FIXED** (with note) | `lib/core/memory_pressure.dart` (new, #164): `MemoryPressure.releaseCaches()` clears `PaintingBinding.instance.imageCache` + live images, `EmbeddingGemmaService.instance.releaseCaches()`, and `GhostBrain.releaseCaches()` (nulls `_exemplars`, `_nativeExemplars`, `_nativeKbVectors` — #164's `ghost_brain.dart` diff is additive only). Wired via `lib/screens/main_shell.dart:1154,1171,1214–1215`: `_MainShellState with WidgetsBindingObserver`, `addObserver`, `didHaveMemoryPressure() → MemoryPressure.releaseCaches()`. `test/memory_pressure_test.dart` covers it. Note: the **native** `MainActivity.onTrimMemory` (`:139–141`) still calls only `embeddingBridge.onTrimMemory(level)` (EmbeddingGemma-only), and no explicit audio-buffer release was found — the widening lives on the Dart observer path. |
| 6 | 16 bare `pumpAndSettle()` | **FIXED** | Zero bare calls remain repo-wide. Code search finds 4 `pumpAndSettle` hits total; the only code hits are 10 call sites across 3 test files, all with a timeout: `test/memory_pressure_test.dart:34,45`, `test/ghost_avatar_mic_level_test.dart:26,54`, `test/sentinel_forge_handoff_test.dart:74,79,168,251,270,300` — all `await tester.pumpAndSettle(const Duration(seconds: 10))`. (The 4th search hit is a docs file.) |
| 7 | 15 sequential EQ prefs writes | **FIXED** | `lib/core/playback_fx.dart:143–175` `saveEqPresetBands`: one native `saveEqPreset` channel call carrying all 15 gains (5 s timeout); per-band `setDouble` only as fallback, with rollback to the previous preset on failure. `test/eq_preset_batch_test.dart` asserts 1 native call + 0 `setDouble` calls on the happy path, 15 fallback writes + rollback on failure. Native side verified coherent: `MainActivity.kt:667–680` writes all 15 bands to the **same** `FlutterSharedPreferences` (`flutter.eq15_band_$i`) in one `editor.apply()`, so Dart's `prefs.reload()` after a successful native save reads the new values. |
| 8 | Raw Thread per platform call | **FIXED** | Both remaining `Thread(` hits in Kotlin are thread-**factory** lambdas for shared executors, not per-call spawns: `MainActivity.kt:88–89` `Executors.newCachedThreadPool { r -> Thread(r, "MainActivityBridge-…") }` (used by `runAsync` at `:128` via `bridgeExecutor.execute`, shut down in `onDestroy` at `:145`); `EmbeddingGemmaBridge.kt:27–28` `Executors.newSingleThreadScheduledExecutor { r -> Thread(r, "EmbeddingGemmaWorker") }`. |
| 9 | Animated blur on Mali-G57 | **PARTIAL** | PR #163's own verification found **no `BackdropFilter` / `ImageFilter.blur` anywhere in `lib/`** — the audit's premise was wrong; the animated per-frame cost on the workbench/library surface is the CyberBackdrop itself (animated scene art + live GPU shader at 30 fps, `shaders/backdrop.frag`, `AmbientBackdrop` painter fallback). Nothing was deleted or gated on speculation (correct per the plan's "measurement first"). Code-side measurement harness exists: the T4A per-surface Doctor baseline + `RESET FRAME BASELINE` button + the existing `ANIMATED CYBER BACKDROP` settings toggle, with a Moto G ON/OFF procedure written in the PR #163 body. **Missing limb:** the Moto G before/after numbers themselves — explicitly "NOT yet run" in the PR body, Glenn-side. |

### T5-Q8R (data/CI/QA, limit clamp) — FIXED

`android/app/src/main/python/sovereign_yt/bridge.py:393–398` (new, #165):

```python
def _clamp_search_limit(limit):
    try:
        value = int(limit)
    except (TypeError, ValueError):
        return 15
    return max(1, min(50, value))
```

Applied at `search_media` (`:405`) before `_search_media_impl`, so both `ytsearch{limit}:` (`:420`) and `scsearch{limit}:` (`:418`) receive only the clamped value, as does the result slice (`:424`). Clamping (not error JSON) is the documented choice — the test file header documents it. Tests: `test/python/test_bridge_input_boundaries.py` — `limit` 0/−1/huge (1e9, both sources)/`None`/string `"15"`, empty + Unicode queries, non-URL `get_available_formats` → clean error JSON. (Huge-`limit` is asserted via the clamped target, not a live probe — the test file notes a live fetch would be wasteful.)

### T6-m1 (MCP/Ghost, IS_PENDING orphans) — STILL OPEN

`android/app/src/main/kotlin/com/sovereigntagger/StorageBridge.kt` at `94d604e`:

- `exportTextToDownloads` (`:1031–1057`): `openOutputStream(uri)?.use { it.write(...) }` — a null stream still publishes an empty file; `update()` result unchecked (`:1045`); the `catch` returns `null` with **no row deletion** — a write throw leaves an orphaned `IS_PENDING=1` row. Legacy branch writes directly, no `.tmp`/rename.
- `exportConfig` (`:1256–1294`): identical shape — `?.use` write, unchecked `update()` (`:1283`), catch returns `null` with no delete.
- Precision note: the photo export paths (`exportPhotoToPictures` `:227–234`, `exportPhotoFileToPictures` `:399,449`) **do** check the publish `update()` row count and delete the row on failure — but that hardening predates audit #4 (it is not a T3B fix; Stream B built nothing). The finding as filed names the two Downloads functions and the legacy branches, and those are unchanged.

### T6-m2 (MCP/Ghost, Ghost error shape) — FIXED

`lib/services/ghost_brain.dart:24–33`: `GhostReply` now carries `final String? errorCode; final String? errorId;` Stable codes with ID echo verified in production code: `unknown_sentinel_number` (`:2033,2044,2059,2071`), `sentinel_open_failed` (`:2036`), `sentinel_mark_failed` (`:1992,2063`), `sentinel_ignore_failed` (`:2003,2073`), `pipeline_refused` (`:1891,2049`), `pipeline_unavailable` (`:1894,2051`). `test/ghost_tool_eval_test.dart` group `'stable error shape (T6-m2)'` (6 tests) asserts each code + echo (`errorId == '7'`, `'hit-1'`, `'hit-2'`, …).

### T6-m3 (MCP/Ghost, FFmpeg wall-clock timeout) — STILL OPEN

Same gap as T3-M4 (one fix, filed from both lenses). See T3-M4 above — no watchdog, no timeout, queue still head-of-line blocking.

---

## §3 — Verdict table (all 7 majors, all 32 minors)

| ID | Sev | Verdict | Fixing PR / evidence |
|---|---|---|---|
| T3-MAJ1 | MAJOR | **STILL OPEN** | No `ThumbnailRepository`; `StorageBridge.kt:359,363,515,522`; `storage_client.dart:142,166` still 256 |
| T4-M1 | MAJOR | **FIXED** | #162 — `frame_telemetry.dart`, `main.dart:27`, `main_shell.dart:1177,1220`, `photos_screen.dart:83`, `settings_screen.dart:2387` |
| T4-M2 | MAJOR | **FIXED** | #162 — `widget_goldens_test.dart` + 4 checked-in goldens |
| T4-M3 | MAJOR | **FIXED** | #163 — `tab_workbench.dart:1856` → `pcm_wave_view.dart` (`RepaintBoundary`) |
| T6-M1 | MAJOR | **FIXED** | #166 — `ghost_tool_eval_test.dart` (12 intents + 2 mis-route) |
| T6-M2 | MAJOR | **STILL OPEN** | `whisper_model.dart:68`, `whistle_model.dart:61`, `embedding_model.dart:366` — `connectionTimeout` only |
| T6-M3 | MAJOR | **STILL OPEN** | `speech_to_text.dart:193` — no `job_id` shape |
| S12 | MINOR | **FIXED** | #148 — `tagger_web_screen.dart:43–57,90–93,110–113` |
| S13r | MINOR | **FIXED** | #155 (DOC5-A) — doc now SOV2, XOR noted as removed |
| S14r | MINOR | **FIXED** | #156 — `secret_store.dart` record return, `main.dart:32–38`, `settings_screen.dart:1150–1165` |
| S6py | MINOR | **STILL OPEN** | PR-M blocked; not opened; no merged PR touched `spider.py` |
| N1 | MINOR | **STILL OPEN** | `cloud_pcloud.dart:24,45–52,57–76` — implicit flow unchanged |
| N2 | MINOR | **STILL OPEN** | 0 `BiometricPrompt` / `setUserAuthenticationRequired` hits repo-wide |
| N3 | MINOR | **FIXED** | #148 — `MainActivity.kt:93–97`, manifest `:24` |
| N4 | MINOR | **STILL OPEN** | `dart.yml` — tags, M7, no `paths:`/`concurrency:`, no secret/SBOM gates |
| N5 | MINOR | **STILL OPEN** | No readelf gate in either workflow |
| N6 | MINOR | **GATE PRESENT** | #149 — `.license-waivers.json`, `tools/check_license_waivers.py`, `test/python/test_check_license_waivers.py`; full verdict is Track 3's |
| T3-M1 | MINOR | **STILL OPEN** | `video_dsp_builders.dart` — 4 copy branches, no `+faststart` |
| T3-M2 | MINOR | **STILL OPEN** | `Id3Tagger.kt:86` — artwork bytes written as-is, no cap |
| T3-M3 | MINOR | **STILL OPEN** | `whisper_model.dart` — no Range, `.part` deleted, no disk check |
| T3-M4 | MINOR | **STILL OPEN** | `ffmpeg_executor.dart` — no watchdog; `durationMs` progress-only |
| T3-M5 | MINOR | **STILL OPEN** | No abort-latency / PCM-MD5 tests; pre-launch-only cancellation tests |
| T3-M6 | MINOR | **STILL OPEN** | `PcmRecorderBridge.kt:56` — still `MIC` |
| T3-M7 | MINOR | **STILL OPEN** | 0 `Silero`; `VAD` hits docs-only |
| T3-M8 | MINOR | **STILL OPEN** | `tab_pipeline.dart` — in-memory `_queue`, no persistence |
| T3-M9 | MINOR | **STILL OPEN** | `speech_to_text.dart:188` — `.srt` deleted in `finally` |
| T4-16KB | MINOR | **STILL OPEN** | No readelf gate (same as N5) |
| T4-JSON | MINOR | **STILL OPEN** | Measured only (`benchmark_test.dart`); no rewrite; PR-N still Glenn's |
| T4-analyze | MINOR | **CLOSED BY DECISION** | KEEP `--no-fatal-infos` recorded in PR #164 body; `dart.yml` unchanged |
| T4-bench | MINOR | **FIXED** | #164 — `test/benchmark_test.dart` (4 benchmarks, CI) |
| T4-trim | MINOR | **FIXED** | #164 — `memory_pressure.dart` + `main_shell.dart:1214–1215` |
| T4-pump | MINOR | **FIXED** | #164 — 0 bare; 10 sites with 10 s timeout |
| T4-EQ | MINOR | **FIXED** | #164 — `playback_fx.dart:143`, one native `saveEqPreset` |
| T4-thread | MINOR | **FIXED** | #164 — only executor thread-factory lambdas remain |
| T4-blur | MINOR | **PARTIAL** | No animated blur exists; harness exists; Moto G numbers still owed |
| T5-Q8R | MINOR | **FIXED** | #165 — `bridge.py:393–398` clamp 1–50 + boundary tests |
| T6-m1 | MINOR | **STILL OPEN** | `StorageBridge.kt:1031,1256` — unchecked `update()`, no delete, no `.tmp` |
| T6-m2 | MINOR | **FIXED** | #166 — `GhostReply.errorCode/errorId` + 6 eval tests |
| T6-m3 | MINOR | **STILL OPEN** | Same gap as T3-M4 |

**Counts:** majors 4 FIXED / 3 STILL OPEN. Minors 12 FIXED / 1 PARTIAL / 1 present-but-deferred (N6) / 18 STILL OPEN. (12 + 1 + 1 + 18 = 32.)

---

## §4 — Regressions

**None found.** Checked each merged audit-4 PR for breakage of previously-holding behavior:

- #162: additive telemetry + goldens; `PcmWavePainter` extracted to its own file, CI green.
- #163: `PcmWaveView` extraction + Doctor reset button; no behavior change beyond the boundary.
- #164: `saveEqPreset` native path writes to the same `FlutterSharedPreferences` keys the Dart side reads (`MainActivity.kt:667–680`), so `prefs.reload()` is coherent; per-band fallback + rollback preserved. `ghost_brain.dart` diff is additive (`releaseCaches` only). Executor change preserves `runAsync` semantics.
- #165: clamp is the intended behavior change (documented in the test file).
- #166: `GhostReply` gains optional fields; no existing reply shape changed.
- #148: `dispose()` clears cookies/cache only when the WebView screen is popped (not on rebuild); redirect re-validation shows a blocked state rather than loading.
- #156: `migrateLegacyTokens`'s only live-code caller is `main.dart`; success path unchanged.

No new findings filed (per the brief: do not file new findings for closed items; none were found for open ones beyond what audit #4 already states).

---

## §5 — Carried audit #3 items (not re-counted; brief-scoped)

- **C1–C4 (MAJOR, workflow-gated) — STILL OPEN**, verified via the workflow files at `94d604e`: C1 M7 (`dart.yml` still `pull_request: branches: [main]`, patch unapplied); C2 `dart.yml` still has no `concurrency:`; C3 `dart.yml` still has no `paths:`; C4 still tag pins (`checkout@v4`, `flutter-action@v2`) — SHA-vs-tag still Glenn's decision. C5–C9 were not re-verified on this track (outside the brief).
- **Q2 / Q10 — merged via #151 / #159** (`fix(audit3-w2-11)` and `fix(audit3-w2-16)`, both merged). Per the brief these are Track 4's (W2-11/W2-16) — recorded here only as a merge fact, no verdict duplicated.
- **S9/S15** standing decisions — unchanged, not re-litigated.

## §6 — Decisions still open (D-items, recorded, none decided)

D1 (build `ThumbnailRepository`?), D2 (AndroidX ExifInterface 1.4.2 migration — the legacy import still stands in both `ExifOrientation.kt` and `StorageBridge.kt`), D3 (extend `createWriteRequest` grant flow to batch tag edits), D4 (Whisper migration FFmpegKit → whisper.cpp JNI), D5 (disk-space rule 2x vs 1.5x), D7 (Q5_1 swap, device verification first), PR-N (Drift-vs-JSON), N1 PKCE/App Link + pCloud console change, N2 biometric Class 3 gate, C4 SHA-vs-tag, C9 release practice, C13 RTDN/Integrity backend, signing route, versionCode scheme, D9 AC/DC fixture (audit #4 proposes close — still Glenn's call), 16 KB date re-check in Play Console. No merged PR in #148–#166 decided any of these.

## §7 — Device / Glenn-side legs still owed

- WebView (gates S12/N3 acceptance): Genius page close/reopen session check; 302-to-off-allowlist block; overlay tap-through on the backup-passphrase screen.
- Frame profile (gates T4-M1/T4-M2/T4-M3/blur): Moto G frame profile on the wave view; blur/backdrop ON-vs-OFF before/after numbers via the Doctor baseline + `RESET FRAME BASELINE` procedure in the PR #163 body.
- Whisper resume / silence gate (gates T3-M3/T3-M7 — both still open, so these checks gate unbuilt work, not the merges).
- Host gate + Moto G smoke for the merged wave (#148–#166) — still outstanding.

## §8 — Corrections to prior records (verified on main)

1. **Stream B's "ExifOrientation.kt does NOT exist" is wrong on main.** It exists at `94d604e` with the legacy `android.media.ExifInterface` import. Stream B read a stale `fix/audit2-m4-base` checkout.
2. **Stream B's "loadPhotoThumbnail applies NO rotation on either leg" is wrong on main.** At `94d604e` the fallback leg rotates (`StorageBridge.kt:363`). The audit #4 plan-body premise holds on main.
3. **S13r was fixed by DOC5-A #155, not by SEC4-A #148** (SEC4-A's file list contains no doc file).
4. **T6-m1 precision:** the photo export paths already check the publish `update()` and delete on failure (pre-audit-#4 hardening); the finding's named functions (`exportTextToDownloads`, `exportConfig`) and legacy branches are the still-open part.

## §9 — Method, limits, and compliance

- Read-only throughout: no branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees. All evidence via `gh api` (commit/tree/contents/pulls/search). No execution-risk flag tripped on this track. `spider.py`/`updater.py` never opened (PR-M block). The 16 open handbook PRs (#117, #132–#147) and #147 were not re-audited (docs-only, out of scope).
- Dart suite / `flutter analyze` / device behavior were **not** run from this VM (no checkout at `94d604e`; no Flutter run attempted). Adjudication rests on CI: head `94d604e` shows 3/3 check-runs success, and each merged PR was CI-green + MERGEABLE/CLEAN at merge per the brief (verified merged; per-PR check rolls not re-pulled). Local test counts quoted above (e.g. 11/11 goldens, 20/20 Ghost eval) are as reported in the merged PR bodies, not re-run here. Python suite not re-run locally.
- Evidence copies (API-fetched files at `94d604e` + tree list): `~/workspace/tagger-prs/audit7/evidence/94d604e/`.
- Report saved: `~/workspace/tagger-prs/audit7/track-reports/track2-audit4.md`.
