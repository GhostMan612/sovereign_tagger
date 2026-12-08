# Second Deep Adversarial Audit — Sovereign Tagger, main `f74c027`

**Audited head:** `f74c027` (verified via `git log`, clean tree). Read-only throughout.
**Date:** 4 Dec 2026 (evening). **Auditor:** Phoenix (coordinator + 5 parallel tracks, spot-checked).
**Python suite:** 86 tests, 0 failures (was 64 in the morning; +22 from the #97/#98 test files).

## Verdict: NOT RECONCILED — do not green-light

The safe batch holds — PRs #97–#101 do what they claimed, with only nits. But the morning audit's open items are **all still open**, and this round adds **8 new MAJORs** on top, including two live silent data-loss bugs (D3, D4) and a "FULL VAULT BACKUP" that backs up none of the four data stores (D6). The headline new fact: **there is no Drift/SQLite store at all** — persistence is JSON files + SharedPreferences, so every SQL-handbook item lands as a JSON equivalent, and all search is in-memory linear scans with no migrations, no indexes, and no backup primitive. The handbook lens also paid off: the Flat Curve guard is chain-level only (an all-zero EQ plus any non-EQ filter still reports success), the workbench amp meter calls `setState` per native event, and no mic RMS reaches the Ghost orb at all.

## 1. Safe-batch verification (Track 1)

| PR | Verdict |
|---|---|
| #97 Doctor registry (M3) | **HOLDS**, with a citation nit — entries are true, but two line numbers cited inside them are already wrong: `bridge.py:467` should be `:493` (extractor_args), `bridge.py:407` should be `:433` (USER_AGENT use). Confirmed by grep. The new registry test asserts content, not line numbers, so the drift is invisible to the suite. |
| #98 Bridge guards (m7/m8/m9/m12) | **HOLDS**, with a scope caveat — guards present and correct; m9's `errors` list is populated in the payload but **no Dart code reads it** (see N1). |
| #99 Ghost cookies + bot hint (M5/M6) | **HOLDS**, with a cosmetic nit — cookies use the grabber's exact mechanism; errors throw and surface via the overlay catch — but the user sees `ERROR: Bad state: …` (`StateError.toString()` prefix), not the clean hint. |
| #100 Workbench guard + dead code (M2/M8/m1) | **HOLDS** — guard string byte-identical in all three paths; dead scan/state and the m1 tail verified gone; `SentinelNamingPolicy` correctly kept (test uses it). One wording nit: the PR body says batch errors map to SKIP; the queue maps them to **FAIL** (`workbench_queue.dart:~235-245`) — behavior is correct, the word is wrong. Leftover: `EqMapper.gainAt` now has zero callers (its only caller was deleted `mapToDevice`). |
| #101 Doc nits (m15) | **PARTIAL** — README Q scoping and AGENTS.md `player_skip` hold; the CHAIN.md status board was already stale the moment it merged ("main is at ffe163d" — six commits below `f74c027`). |
| `player_client` sweep | **Zero functional occurrences** — only prose and assertions of its absence. No regressions. |

## 2. Findings

### MAJOR — carried, still open (Track 2 re-checked all of these)

| # | Finding | Evidence |
|---|---|---|
| B1 | Whisper fallback still install-gated, fail-closed out of the box. Secondary invoked with `permitPrepare: false`, so it can never download on demand; model not bundled (only `whistle.cact` in `assets/models/`); only trigger still Workbench transcribe. **New wrinkle:** the error message ("Download the Whisper model from Settings") now points at a Settings download UI that exists — for **EmbeddingGemma**, not Whisper (`settings_screen.dart:1190-1211`) — so a user following it downloads the wrong model. README `:165`/`:231` still overclaim; `useEngine` still zero callers. **Verified.** | `lib/core/voice_input.dart:31-33,76`, `lib/core/speech_fallback.dart:19,52-72`, `lib/core/whisper_model.dart:14-18`, `README.md:165,231` |
| B2 | Viewer still rotation-only for orientations 2/4/5/7; grid thumbnails never EXIF-corrected. Caveat (untested): `ContentResolver.loadThumbnail` on API 29+ may return an already-oriented bitmap, masking the thumbnail bug on newer devices — needs an on-device check. **Verified.** | `StorageBridge.kt:347-366,477-495`, `lib/core/photo_editor.dart:93-112` |
| M1 | Heavy-op guard still never assigned — **now 1 read, 0 writes** (was 4/0; PR #100 deleted the dead scan holding the other three reads). Only remaining read is `sentinelScanStart()` (`ghost_world.dart:722`); Ghost still promises it twice (`ghost_brain.dart:722,1960`). **Verified** (grep: exactly 2 hits — declaration + read). | `lib/services/sentinel_store.dart:352`, `lib/services/ghost_world.dart:718-729` |
| M4 | Cancel still dead during metadata extraction. `bridge.cancel` only flips a flag read inside the download progress hook; `extract_info` never invokes it. **Verified.** | `bridge.py:424-428,463`, `lib/tabs/tab_grabber.dart:432-438` |
| M7 | CI triggers still main-only in both workflows. Fix exists but unpushed; patch verified to exist (636 bytes) and `git apply --check` passes cleanly against `f74c027`. **Verified.** | `.github/workflows/dart.yml:3-8`, `.github/workflows/android-native.yml:3-15`, `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` |
| M2 | **Residual path (Track 4, new):** PR #100's guard is chain-level, not EQ-level. Flat Curve is 8 bands all gain 0; `buildParametricEqFilters` drops every band with `\|gain\| < 0.05`, so it contributes zero filters — but if any non-EQ filter is present (resample, loudnorm), FFmpeg runs, returns success, and the UI reports "Process Complete…" with **zero EQ applied**, while advertising "ACTIVE: general_flat · 8 BANDS". **Verified** (preset bands all 0; drop rule at `parametric_eq_presets.dart:134-145`). | `lib/tabs/tab_workbench.dart:505-517,1220-1222,2674`, `lib/workbench/parametric_eq_presets.dart:20-31,134-145` |

### MAJOR — new, data layer (Track 5; headline: no Drift/SQLite store exists)

`pubspec.yaml:19` declares only `shared_preferences` + `path_provider` — no `drift`/`sqflite`/`sqlite3`; repo-wide grep for SQL terms returns zero hits in executable code. The spec calls this deliberate (`docs/artifact-chain/spec/sentinel.md:336-340`: "No new database dependency… overkill"). Stores are: `sentinel_hits.json`, `ghost_vectors.bin`, GhostMemory in SharedPreferences JSON, `sovereign_library.json`, read-only MediaStore.

| # | Finding | Evidence |
|---|---|---|
| D1 | No FTS5 / no indexed search anywhere. Library search is `String.contains` over the full list; Ghost title matching is Levenshtein over the whole library; the KB "BM25" is hand-rolled in Dart, O(N·terms) per query (sign inverted vs SQL `bm25()` — here higher = better). **Verified.** | `lib/tabs/tab_library.dart:260`, `lib/services/ghost_brain.dart:2592-2611,2645-2665` |
| D2 | No migrations at all; schema bump strands the store. Sentinel `schemaVersion` throws `FormatException('Unsupported Sentinel store schema')` on mismatch with no migration path; GhostMemory has no versioning and throws on wrong-shaped JSON. One corrupt write bricks the store until hand-deleted. **Verified.** | `lib/services/sentinel_store.dart:350,379-413`, `lib/core/ghost_memory.dart:66-120` |
| D3 | **Live data-loss bug:** three Sentinel save paths bypass `ensureLoaded()` and can overwrite the store with an empty hit list — `setScanMetadata`, `saveScanProgress`, `clearScanProgress` call `saveAtomically()` directly. If a prior `_load()` failed, `_hits` is empty and the next scan-end save serializes empty over the real file; the scanner triggers it at every scan end. **Verified** (all three call `saveAtomically()` with no load guard). | `lib/services/sentinel_store.dart:595-616`, `lib/core/sentinel_scanner.dart:299,316-317` |
| D4 | **Live data-loss bug, same shape in playlists:** `load()` sets `_loaded = true` before the `try`; the `catch` only `debugPrint`s and continues empty — the next debounced save writes empty state over the corrupt file. Playlists, favorites, recent silently lost, no recovery. **Verified.** | `lib/core/playlists.dart:44-72` |
| D5 | GhostMemory `_persist()` is not atomic across its three keys — three separate `setString` calls, no transaction; a kill between them leaves history/counts inconsistent. Plus full-blob rewrite of all 120 records on every `recordPlay`. **Verified.** | `lib/core/ghost_memory.dart:147-160,216-224` |
| D6 | "FULL VAULT BACKUP" backs up none of the four data stores — `_backupAll()` collects only settings + EQ presets + `persist_queue`; restore restores only those. A user restoring after reinstall loses the scan index, vector index, play history, and playlists. **Verified.** | `lib/screens/settings_screen.dart:591-650,656-747` |
| D7 | No RRF hybrid fusion; ranking is ad-hoc. Vector search is cosine in Dart + hard-coded `+0.14` snippet bonus, full linear scan, sort-all then `take(topK)`; KB fusion is `bm25 + cos * 2.4` (scale-unbalanced weighted sum, not RRF). The RRF formula `1/(60+r)` exists only in a blueprint doc, not code. **Verified.** | `lib/services/ghost_vector_index.dart:524-529,617-625`, `lib/services/ghost_brain.dart:2607` |
| D8 | Prior-audit "0.35 threshold + top-3 cap" is mislocated — it is **not** the global semantic threshold. `0.35`/`3` exist only as `SentinelGhostProposals.minScore/maxProposals` (`sentinel_scanner.dart:544-546`); semantic play uses different engine-dependent floors (native 0.28 / fallback 0.16, strict 0.46/0.30) with `topK: 5`. Two thresholds, two caps, no shared constant. The audit record needs correcting. **Verified.** | `lib/core/sentinel_scanner.dart:544-546,600-620`, `lib/services/ghost_brain.dart:2394-2429` |

### MAJOR — new, handbook lens (Track 4)

| # | Finding | Evidence |
|---|---|---|
| H1 | Doctor state is bool+string; **no sealed class exists anywhere in `lib/`** (grep: 0 hits; Dart SDK `>=3.0.0` so sealed classes are available). Registry is stringly-typed end to end; `_runDoctor` does unchecked dynamic casts; a new `patch_id` or status string silently lands in the `else` branch. M3 can recur silently. **Verified.** | `lib/screens/settings_screen.dart:68-69,1106-1131,2094-2109`, `doctor.py:18-64` |
| H2 | Workbench live-amp meter calls `setState` on **every native amplitude event** (`_startAmpStream`), rebuilding the workbench subtree and repainting a painter whose `shouldRepaint` unconditionally returns `true`. Handbook §8 prescribes `ValueNotifier<List<double>>` + `super(repaint: bars)` + `shouldRepaint => false`. **Verified** (read the listener verbatim). | `lib/tabs/tab_workbench.dart:686-695,1849,3594` |
| H3 | No mic RMS reaches the Ghost orb or any listening waveform. `VoiceInput` exposes no amplitude stream; `PcmRecorder.amplitudes()` has exactly one Dart listener (the workbench meter). The orb "pulses" from a 33 ms motion timer, not from voice. Handbook §7 amp / §8 listening waveform unwired. **Verified.** | `lib/core/voice_input.dart:18-74`, `lib/core/pcm_recorder.dart:12-14`, `lib/widgets/ghost_avatar.dart:310,559` |
| H4 | Two `EventChannel` `onError: (_) {}` swallows: `ytdlp_events` (`tab_grabber.dart:143`) and share (`main_shell.dart:1158`) — a native stream error vanishes with no status update. (Extends m11, which covers the `finished`-event-loss consequence on the same grabber line.) **Verified.** | `lib/tabs/tab_grabber.dart:143`, `lib/screens/main_shell.dart:1158` |
| H5 | 13 untyped `MethodChannel`s, zero Pigeon; `ytdlp` (7+ string methods + JSON round-trip with unchecked casts), `storage` (~20 methods, secrets-adjacent), `audio_fx` (gains + backend as raw strings), `id3` (`Map<Object?,Object?>` casts) ranked as Pigeon candidates. Backlog, not a single bug. **Verified.** | `MainActivity.kt:213+`, `lib/tabs/tab_grabber.dart:894,1044`, `lib/core/playback_fx.dart:23,73,105-118` |

### MINOR — carried, still open (Track 2)

| # | Finding |
|---|---|
| m2 | Empty catches: **115** (was 116; one removed from `main_shell.dart`). Both Python cases still present (`updater.py:947-950` manifest write; `spider.py:242-243` enrichment). |
| m3 | `GhostWorld.sentinelHit()` still no GhostBrain caller (only `AppGhostWorld`'s own fallback). |
| m4 | Screen status changes still bypass the Ghost audit trail — `recordGhostAction()` called only from `AppGhostWorld`. |
| m5 | Forge mount-time prefill still overwrites unconditionally; GHOST GUESS prefill-only intact. |
| m6 | Dead Kotlin channel methods `updateFullStack` / `getDoctorRegistry` still without Dart callers. |
| m10 | Dart format handling: all three still present (`(f as Map)` in a `try` catching only `PlatformException` at `tab_grabber.dart:1072`; `(data['track_count'] as num)` at `:1066`; null-id → `"null"` dedup collapse at `:1023-1032`). |
| m11 | Finished-event loss still present — EventChannel swallows errors; `_startDownload` depends entirely on the `finished` event. |
| m13 | SEC1: new backups AES-256-GCM, no XOR writes; legacy XOR decode still a live import fallback in three places; `LEGACY_PHASE38_SECRET` still ships. (Clarification: legacy-encrypt code at `StorageBridge.kt:1205-1215` is inside the Settings self-test only — in-memory round-trip, not a production write.) |
| m14 | SEC2: five keys via `SecretStore`/Keystore; migration still lazy per-read, no boot sweep; `acr_host` still plaintext (hostname, not a credential). |

### MINOR — new (Track 3 fresh scan; Track 4/5 minors)

| # | Finding | Evidence |
|---|---|---|
| N1 | m9 half-fixed: #98's playlist `errors` list is written by Python but read by nobody in Dart — `_onFinished` reads only `data['items']`; job reports "N Tracks Ready Below" with no mention of failures. (Same finding as Track 1's m9 caveat — counted once.) | `bridge.py:538-575`, `lib/tabs/tab_grabber.dart:455-470` |
| N2 | Two more dead MethodChannel methods (same class as m6): `describeMedia` and `scanFile` — `StorageBridge.scan()` reachable only via the dead `scanFile` handler. | `MainActivity.kt:396-398,414-417`, `StorageBridge.kt:1023` |
| N3 | #97's corrected registry already cites wrong line numbers (same as Track 1's nit — counted once): `bridge.py:467` → `:493`, `:407` → `:433`. Test pins content, not line numbers. | `doctor.py:27-49` |
| N4 | Four dead `SentinelSummary` getters: `missingArtCount`, `missingLyricsCount`, `badNamesCount`, `uncompletableCount` — zero readers in `lib/` (GhostBrain reads only `openCount`/`bySeverity`/`byIssue`). | `lib/services/sentinel_store.dart:229,247-251,483-498` |
| N5 | `EqMapper.gainAt` dead — zero callers (its only caller was deleted `mapToDevice`). **Verified** (definition only). | `lib/core/eq_mapper.dart:11` |
| N6 | `SentinelNamingPolicy.computeSeverity` dead, and the policy class now has **zero production callers** — test calls only `formatExpectedFilename`/`evaluateIssues`. M8's drift risk is sharper, not smaller. **Verified** (definition only). | `lib/services/sentinel_store.dart:277` |
| N7 | Two dead public getters on `WorkbenchQueue`: `isRunning`, `maxReportedOverall` (private fields used internally, getters never read). | `lib/workbench/workbench_queue.dart:18,22,25,32` |
| N8 | `CloudSettings.vaultUnavailable` set but never read — a vault-unavailable signal nothing observes. | `lib/core/cloud_settings.dart:43,70,78,125` |
| N9 | Dead Kotlin `PythonRuntime.resolveContainedDirectory` — a path-containment guard with zero call sites; overlay bootstrap never calls it. Either wire it or delete it; as-is it gives a false sense of containment. | `PythonRuntime.kt:26-38` |
| D9 | No indexes; every lookup is a linear scan, including an O(n·m) upsert (`upsertAll` does `indexWhere` per hit). Fine at small N, unbounded at library scale. | `lib/services/sentinel_store.dart:520-551`, `lib/core/ghost_memory.dart:184-190` |
| D10 | Corrupt/truncated `ghost_vectors.bin` silently accepted as a partial index — short reads `break` with no error; outer catch only `debugPrint`s and still sets `_diskLoaded = true`. | `lib/services/ghost_vector_index.dart:190-246` |
| D11 | No STRICT equivalent: lenient `fromJson` silently coerces bad types to defaults (`size`/`dateAdded` → 0, `severity` → `'medium'`). | `lib/services/sentinel_store.dart:193-226`, `lib/core/ghost_memory.dart:40-58` |
| D12 | Playlists/favorites lost by a kill inside the 600 ms save debounce; `saveScanProgress` rewrites the entire `sentinel_hits.json` on every progress tick (write amplification). | `lib/core/playlists.dart:56-72`, `lib/services/sentinel_store.dart:473-480` |
| H6 | 15-band SAVE PRESET snackbar fires before fire-and-forget `SharedPreferences.setDouble` writes complete — a prefs failure still reports saved. (Contrast `eq_presets_screen.dart` `_savePreset`, which awaits and reports failure.) | `lib/tabs/tab_workbench.dart:2735-2800` |
| H7 | `WaveformStudio` `CustomPaint`s lack `RepaintBoundary` (static content, low impact). | `lib/widgets/waveform_studio.dart:187-213` |
| H8 | `pcm_events` has no `onError` at source or sole listener — a native PCM error becomes an unhandled async error. | `lib/core/pcm_recorder.dart:12-14`, `lib/tabs/tab_workbench.dart:688` |
| T1n | #99 cosmetic: user sees `ERROR: Bad state: <hint>`; #101 CHAIN board stale at merge (see §1). | — |

### Corrections to the morning audit (verified on f74c027)

1. **M8's drift risk is worse, not better:** the policy class survives solely as test scaffolding for two of three methods (N6).
2. **"0.35 threshold" mislocated** (D8) — correct the audit record: it describes only `SentinelGhostProposals`, not Ghost semantic play.
3. **M1 read count 1/0** (was 4/0); `sentinelScanStart()` does return a blocked message if the guard were true — the branch can never fire, which is the point.
4. **B1 Settings nuance:** the download UI the error points at is for EmbeddingGemma, not Whisper.
5. **B2 caveat:** `loadThumbnail` on API 29+ may mask the thumbnail bug — on-device check needed.
6. **PR #100 body wording:** batch errors map to FAIL, not SKIP.

## Verified clean

- **Stubs/placeholders:** zero `TODO`/`FIXME`/`XXX`/`HACK`, zero `UnimplementedError`, zero placeholder/lorem strings, zero commented-out code blocks, zero mock/fake data in production (word-boundary grep; earlier raw hits were `toDouble` false positives).
- **Safe batch:** #97–#100 hold as claimed (see §1); Python 86/86; `player_client` zero functional occurrences.
- **Channels:** every Dart-invoked MethodChannel method has a Kotlin handler; all three EventChannels have listeners; `CoreUpdaterBridge` exists in the production flavor source set and `execute(fullStack=true)` does call `execute_full_scorched_earth`.
- **Python entry points:** every single-occurrence Python def has a real Kotlin `callAttr` caller or is a test helper.
- **Bound parameters / injection:** no SQL string exists anywhere; Kotlin `ContentResolver` uses `selection` + `selectionArgs` (bound) or constant selections — no interpolated query.
- **Atomic writes where implemented are correct:** sentinel `.part` + `flush: true` + `rename`; vector `.tmp` + length check + `rename`; playlists `.tmp` + `rename`; `pending_import_store.dart` `.part` + `rename` + SHA-256 — the strongest of the four. All same-directory renames.
- **No `cp` of a live WAL `.db`:** no WAL DB exists to copy; the `File.copy` calls found copy media/model files. `SecretStore` verified Keystore-backed with write-then-readback verification.
- **Orb/avatar/backdrop conformant:** `GhostAvatar` (`ChangeNotifier` + `super(repaint: motion)` + `RepaintBoundary`, 33 ms timer, no `setState` per frame, timer cancelled in `dispose`); `CyberBackdrop` same shape; overlay controller disposed; no `AnimationController` leak found in the six owners (three line-verified, three existence-verified).
- **`context.mounted` sample clean:** 9 async sites hand-checked, all guarded; `analysis_options.yaml` includes the recommended lints set — but 1,304 `await` sites were not exhaustively audited and `flutter analyze` was not run here (untested residual, not verified-absent).
- **Settings/preferences:** no write-only `SharedPreferences` keys; every `set*` has a matching `get*`. `GhostTone` switch exhaustive. No other dead-candidate from the 1,115-definition Dart scan survived verification.
- **Assets/manifest:** pubspec assets + shaders exist on disk; fonts resolve; manifest entries resolve (incl. `sovereigntagger://pcloud` scheme). README's pCloud claim verified true.

## Could NOT verify (why)

- **Dart suite + `flutter analyze`:** no Flutter/Dart toolchain on this VM. All Dart findings are grep/code-inspection only; CI is the only proxy, and per M7 it doesn't run on non-main-base PRs.
- **Anything on-device:** EXIF rendering, Whisper transcribe, cancel timing, event loss, crash-consistency (D3/D4/D5/D12), `loadThumbnail` orientation behavior, amp-meter frame cost — all code-inspection only.
- **Python suite environment note:** two tracks ran `python3 -m unittest discover` cleanly (86 OK); one track hit "No module named pytest" (pytest is not the runner — unittest is) and another hit an import error running from the wrong directory. The suite itself is verified.
- **Cost reasoning:** scan/ranking costs are from schema + query text (linear scans, sort-all-then-take), not measured on a 5k-track library; no `EXPLAIN QUERY PLAN` analogue exists for in-memory Dart scans.
- **Dynamic dispatch:** the dead-code scan covered definitions by name occurrence; calls via `Function` tear-offs or string-based invocation could hide a caller, though no such pattern was seen for flagged names.

## 3. Implementation plans (per finding, grouped into PR-sized batches)

**How to read:** each batch lists files, the handbook pattern with exact API names, tests to add, and what verifies where. Dart changes: no `flutter analyze`/`flutter test` on this VM — CI is the proxy; device checks stay Glenn-side. Handbook §7 (orb) and §14 (sealed classes) snippets were layout-scrambled/reconstructed — plans citing them say **verify against a compiler** before pasting. Order is priority order, not the only order.

### PR-A — Data-loss guards (D3, D4, D5) — highest priority
- **D3** (`lib/services/sentinel_store.dart:595-616`): gate every `saveAtomically()` on a successful load — add a `_loadedOk` flag set only by a successful `_load()`; `setScanMetadata`/`saveScanProgress`/`clearScanProgress` throw or no-op if not loaded (fail loudly, never serialize an empty list over a good file). Handbook pattern: Pack 3 "load-or-abort, version-gate writes". Tests: Dart unit test with a corrupt `sentinel_hits.json` fixture asserting the file is byte-identical after a scan-end save attempt. Verify: CI (`flutter test`); device: corrupt-file smoke.
- **D4** (`lib/core/playlists.dart:44-53`): `load()` must NOT set `_loaded = true` before the `try`; on catch, keep the raw bytes (quarantine to `sovereign_library.json.corrupt`) and surface an error state instead of starting empty; `_scheduleSave()` must refuse to write while load failed. Handbook pattern: Pack 3 `PRAGMA quick_check` analogue — validate before clobbering. Tests: corrupt-file fixture test asserting playlists survive + quarantine file exists. Verify: CI; device: kill-mid-write smoke.
- **D5** (`lib/core/ghost_memory.dart:216-224`): collapse the three-key persist into a single JSON blob written by one `setString` (one write, one crash boundary), or write-then-verify. Handbook pattern: Pack 1 one `BEGIN IMMEDIATE … COMMIT` per batch (single-transaction analogue). Tests: unit test asserting history/counts stay consistent after a simulated partial write. Verify: CI.

### PR-B — Doctor sealed states (H1; kills the M3 class)
- **Files:** new `lib/core/doctor_state.dart`; `lib/screens/settings_screen.dart:68-69,1106-1131,2094-2109`.
- **Pattern (handbook §14, Dart 3):** `sealed class DoctorState` + `final class DoctorChecking / DoctorReady({required List hits, required String ytdlpVersion, required int registrySize, String? hint}) / DoctorFailed({required String msg})`, exhaustive `switch` in `build()` replacing the bool+string pair; `DoctorPatchId` enum (5 values) so a new/renamed `patch_id` without a `switch` case is a compile error. Python boundary unchanged (JSON stays); PR #97's `test_doctor_registry.py` stays as the Python-side guard. **Verify against a compiler** — the §14 `TrackReady(:final tracks)` destructuring snippet was reconstructed. Tests: `testWidgets` driving `_runDoctor` through Checking → Ready/Failed; add a sixth fake `patch_id` in a test to prove the exhaustive switch fails to compile without handling (or assert the enum covers all registry keys). Verify: CI (`flutter analyze` zero warnings is the actual proof); device: Doctor screen smoke.

### PR-C — EQ-level Flat Curve guard + slider commit discipline (M2 residual, H6)
- **Files:** `lib/tabs/tab_workbench.dart:505-517,1220-1222,1364-1366,1409,2735-2800`; `lib/workbench/parametric_eq_presets.dart:134-145`; `lib/workbench/dsp_builders.dart:260,275`.
- **Pattern (handbook §5):** Slider preview in `onChanged`, commit in `onChangeEnd` — here the commit point is `_filtersForOperation`, so add the EQ-level check in the `"Parametric EQ"` / `"15-Band Equalizer (AutoEq)"` / `"Firequalizer Curve EQ"` branches (or at the `buildParametricEqFilters` call site): if the EQ op contributes zero filters, throw/return the all-zero error even when other filters exist — or surface an explicit warning in `_statusMessage` ("EQ contributed nothing — all bands at zero"). Also fix the "ACTIVE: general_flat · 8 BANDS" label to count non-zero bands. **H6:** `await` the `SharedPreferences.setDouble` writes in SAVE PRESET before showing the snackbar (copy `eq_presets_screen.dart:133-141` `_savePreset`, which awaits and reports failure). Tests: unit tests on `buildParametricEqFilters` (all-zero → empty) + the branch guard; widget test for the snackbar-on-failure path. Verify: CI; device: Flat Curve + loudnorm run must error/warn, not "Process Complete".

### PR-D — Orb/waveform performance + mic RMS wiring (H2, H3, H7)
- **Files:** `lib/tabs/tab_workbench.dart:686-695`; `lib/core/pcm_recorder.dart:12-14`; `lib/core/voice_input.dart:18-74`; `lib/widgets/ghost_avatar.dart`; `lib/widgets/waveform_studio.dart:187-213`.
- **Pattern (handbook §7/§8):** replace the amp listener's `setState` with a `ValueNotifier<List<double>>` bars + painter `super(repaint: bars)` and `shouldRepaint => false` (copy the §8 `WaveformPainter` shape); wire mic RMS into the orb — expose an amplitude stream from `VoiceInput` (or a shared amp bus fed by `PcmRecorder.amplitudes()`), feed `GhostAvatar._motion`'s amp input so the orb pulses from voice, not the 33 ms timer; add `RepaintBoundary` around `WaveformStudio`'s `CustomPaint`s. **Verify against a compiler** for any pasted §7 orb snippet (reconstructed). Tests: widget test asserting no widget rebuild per amp event (pump + count builds); unit test on the RMS→amp mapping. Verify: CI; device: frame profiling during recording + listening (the actual proof the `setState` storm is gone).

### PR-E — EventChannel errors + Pigeon backlog (H4, H8, H5, m11)
- **Files:** `lib/tabs/tab_grabber.dart:143,400-427`; `lib/screens/main_shell.dart:1158`; `lib/core/pcm_recorder.dart:12-14`; Pigeon candidates `lib/core/playback_fx.dart`, `lib/core/tag_io.dart`, `MainActivity.kt:213+`.
- **Pattern (handbook §18):** replace both `onError: (_) {}` with handlers that surface the error to status (`_statusMessage` / snackbar) — copy the proper `onError: (Object error, StackTrace stackTrace)` shape already used in `ghost_memory.dart:128` / `sentinel_store.dart:420`; add `onError` at the `pcm_events` source and its sole listener. **m11:** `_startDownload` needs a completion fallback — if the bridge's `success` return arrives without a `finished` event within a timeout, complete the job from the return value instead of hanging. **Pigeon (staged):** adopt Pigeon for `ytdlp` first (typed `jobId`/cancel also serves M4), then `storage`, `audio_fx`, `id3` — codegen + new pubspec dep, so this needs a Flutter machine and compiler verification; do the Dart-side typed wrapper first, codegen second. Tests: unit test driving a fake event error into `_onEvent`; widget test for the timeout fallback. Verify: CI; device: kill-the-stream smoke.

### PR-F — B1 Whisper (needs Glenn's call on the shape)
- **Decision first:** (a) in-app model download path, or (b) correct the README claim + fallback error message to point at the real trigger (Workbench transcribe). If (a): reuse the EmbeddingGemma download UI as the template (`lib/screens/settings_screen.dart:1190-1211` `_downloadEmbeddingGemma` + `:1421` cancel), add a Whisper model entry downloading 141 MB `ggml-base.en.bin` via `WhisperModel.ensure`, and change `SpeechFallback.transcribe` to call `secondary.prepare()` (currently `permitPrepare: false` at `speech_fallback.dart:72`) so the fallback can fetch on demand. If (b): README `:165`/`:231` corrected, error message at `speech_fallback.dart:19` retargeted to Workbench transcribe. Either way: wire `useEngine` (`voice_input.dart:76`) to a real engine picker or delete it. Tests: unit test on the fallback path with/without model present; widget test on the download UI (if (a)). Verify: CI; device: fresh-install voice test (the actual proof).

### PR-G — B2 EXIF (needs device verification)
- **Files:** `android/app/src/main/kotlin/com/sovereigntagger/StorageBridge.kt:347-366,477-495`; mirror `lib/core/photo_editor.dart:93-112`.
- **Pattern:** extend `applyExifRotation` to the full 8-value map (orientations 2/4/5/7: flip + transpose, not just rotate) and call it from `loadPhotoThumbnail` as well as `loadPhoto`. No handbook pattern applies (no EXIF material in either handbook — noted in the notes files). Tests: unit test on the orientation→transform mapping for all 8 values. Verify: CI (Kotlin compiles via Android job); device: mirrored/transposed photo render check + thumbnail orientation check (the actual proof; also settles the API 29+ `loadThumbnail` caveat).

### PR-H — M7 (no new work)
- Already built: patch at `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` removes the `branches: [main]` line under `pull_request:` in both workflows; `git apply --check` passes cleanly against `f74c027`. Needs Glenn's browser/laptop (this VM's token lacks `workflow` scope — the remote rejects workflow pushes). Once pushed, stacked PRs get CI without retargeting.

### PR-I — Dead-code sweep (N2, N4–N9, m3, m6, T1 leftover)
- **Files:** `MainActivity.kt:243,249,396-398,414-417`; `lib/services/sentinel_store.dart:229,247-251,277,483-498`; `lib/core/eq_mapper.dart:11`; `lib/workbench/workbench_queue.dart:18,22,25,32`; `lib/core/cloud_settings.dart:43,70,78,125`; `PythonRuntime.kt:26-38`; `lib/services/ghost_world.dart:688-690` + `lib/services/ghost_brain.dart:117`.
- **Work:** delete dead channel methods (`updateFullStack`, `getDoctorRegistry`, `describeMedia`, `scanFile`) and dead getters/functions (`SentinelSummary` four getters, `computeSeverity`, `gainAt`, `isRunning`, `maxReportedOverall`, `vaultUnavailable` — or wire it if a cloud gate was intended); `PythonRuntime.resolveContainedDirectory`: wire the overlay/bootstrap path through it or delete it (do not leave a guard that guards nothing). `sentinelHit`: either give `GhostBrain` a real caller or remove it from the `GhostWorld` interface. `SfxId.error` now has zero play paths — delete the synth render case + volume entry, or wire a real error sound. Tests: none needed beyond CI; each deletion verified by grep-to-zero first. Verify: CI (`flutter analyze` zero warnings is the proof nothing referenced them).

### PR-J — Dart format handling + event loss (m10, m11)
- **Files:** `lib/tabs/tab_grabber.dart:1023-1032,1066,1072-1077,143,395-427`.
- **Work:** guard `(f as Map)` with a catch that also handles non-`PlatformException` (or check `is Map` before casting); null-safe `(data['track_count'] as num?)`; `_sortFormats` must not map null format ids to the string `"null"` (use a unique key per entry, e.g. index-based fallback). Handbook pattern: none directly — plain defensive Dart; note the handbook's `context.mounted` rule (§18) for any async touch-ups in the same hunks. Tests: unit tests feeding a null `track_count`, a non-map format entry, and two null-id formats. Verify: CI; device: malformed-format smoke (untested live — realistic yt-dlp output is well-formed, likelihood low).

### PR-K — Audit trail + prefill discipline (m4, m5, N1)
- **Files:** `lib/screens/sentinel_screen.dart:281,361,429`; `lib/services/sentinel_store.dart:664`; `lib/tabs/tab_forge.dart:251-265`; `lib/tabs/tab_grabber.dart:455-470`.
- **Work:** call `recordGhostAction()` from the screen-initiated paths (`_sendToPipeline`, `_ignore`, mark-uncompletable) so `evidence['ghost']` is a complete audit log. Forge mount-time prefill: only overwrite fields that are currently empty (copy the GHOST GUESS `_applyGhostProposal` filter-by-unusable/empty + `_fieldRevisions` check at `tab_forge.dart:559-590`). **N1:** `_onFinished` playlist branch reads `data['errors']` and reports `"N ready, M failed"` (with the failure titles) instead of success-only. Tests: unit tests on the prefill filter and the errors-count message; widget test on the audit-trail recording. Verify: CI; device: Forge prefill + playlist-failure smoke.

### PR-L — SEC residuals (m13, m14) — needs Glenn's call on the migration window
- **Files:** `lib/core/storage_client.dart:257-260`; `StorageBridge.kt:55,1153,1163-1164,1211`; `lib/main.dart:137-138,152-155`; `lib/core/secret_store.dart:14-15,24-54`.
- **Work:** decide a migration window, then remove the legacy XOR `0x53`+base64 import fallback (three places) and the hardcoded `LEGACY_PHASE38_SECRET` (it ships in the APK); add a boot sweep that migrates any legacy plaintext token to `SecretStore`/Keystore on first launch after upgrade, instead of lazy per-read migration. `acr_host` stays plaintext (hostname, not a credential — documented, not a secret). Handbook pattern: §17 `flutter_secure_storage` (Keystore-backed, never SharedPreferences). Tests: migration unit tests (legacy value present → migrated + legacy removed). Verify: CI; device: upgrade-with-legacy-tokens smoke.

### PR-M — Docs + nits (D8, N3, T1n, #101 CHAIN board, m2)
- **Files:** `docs/adversarial-audit-2026-12-04.md` (correct the "0.35 threshold" line — it describes only `SentinelGhostProposals`); `docs/artifact-chain/CHAIN.md` (drop the pinned-head claim or replace with a link to the log); `doctor.py:27-49` (fix `:467`→`:493`, `:407`→`:433`) **and** extend `test_doctor_registry.py` to assert cited line numbers resolve (so the test prevents exactly this drift next time); `ghost_chat_overlay.dart:452-455` (strip the `Bad state: ` prefix — throw a plain string or format the error before display); `workbench_queue.dart:~235-245` (PR #100 body wording: FAIL, not SKIP — commit-message correction only, note it in the next PR body, no code change); `m2`: triage the 115 empty catches — at minimum surface the two Python cases (`updater.py:947-950` manifest write, `spider.py:242-243` enrichment) as logged errors instead of silent `pass`. Verify: Python suite (registry test) on this VM; Dart via CI.

### PR-N — Search/ranking + migrations + backup (D1, D2, D6, D7, D9–D12) — architecture decision for Glenn
- **Decision first:** the handbook's vault shape (Pack 4 blueprint D: one SQLite file, FTS5 + vec0 + RRF) would retire D1/D2/D5/D7 at once — but it contradicts the spec's deliberate "no SQLite, overkill" rationale (`spec/sentinel.md:336`), so this is Glenn's call, not a patch. **Smaller path (no DB):** (D9) replace `List.indexWhere` lookups with `Map<String, …>` keyed lookups in `SentinelStore`/`GhostMemory`; (D7) replace `bm25 + cos * 2.4` with RRF `score = 1/(60 + r_fts) + 1/(60 + r_vec)` (handbook Pack 2) and give each path one named threshold constant (fixes D8's two-thresholds problem); (D2) add `schemaVersion`-gated loads with additive migration steps instead of throwing; (D10) checksum/length-verify `ghost_vectors.bin` on load and fail loudly on truncation instead of serving a partial index; (D11) validate types at the write boundary (STRICT-table analogue) instead of coercing in `fromJson`; (D12) flush playlist saves immediately on kill-prone transitions and stop rewriting the whole `sentinel_hits.json` per progress tick (delta progress file or in-memory progress). **(D6):** either include all four stores in `_backupAll()`/`restore()` or relabel it honestly (e.g. "SETTINGS + PRESETS BACKUP") — the current label overstates coverage. Tests: unit tests for RRF ranking, migration steps, corrupt-file handling, backup round-trip. Verify: CI; device: 5k-track library perf smoke + restore-after-reinstall smoke (the actual proof for D6).

### M1 + M4 fix shapes (Track 4 correction — read before building)
- **M1:** assign the guard — handbook §16 says the guard must live outside the isolate call it polices. Assign in `main_shell.dart` `initState` (owns app-wide wiring) as a composite closure OR-ing workbench `_isProcessing`, `FFmpegExecutor` queue depth, and embedding-model load — or minimally have the workbench set `SentinelStore.isHeavyOperationActive = () => _isProcessing` in `initState` and clear it in `dispose`. Note the type is single-owner (`bool Function()?`): a composite closure is needed, or the next owner overwrites the last. Alternatively delete the guard and Ghost's promise (`ghost_brain.dart:722,1960`) — Glenn's call.
- **M4:** the handbook's long-lived-isolate pattern does **not** fix M4 as literally stated — the cancellable work is Python/native (Chaquopy `extract_info`, `MethodChannel.invokeMethod`), not Dart CPU work. Fix is bridge-layer: give `searchMedia`/`getFormats` a `jobId` + cancel path reusing the existing `bridge.cancel()` + `cancelDownload` (verified: download jobs already cancel via `active_jobs`), or run them on a cancellable Kotlin thread. A long-lived Dart isolate would only apply if tag parsing/embedding work ever moves into Dart.

## What would change the verdict

1. PR-A (data-loss guards) + PR-N backup honesty — the live destructive paths closed.
2. B1 + B2 resolved (or B1 honestly re-scoped to what ships).
3. M1 assigned or deleted; M4 bridge-layer cancel; M7 pushed.
4. M2 residual (EQ-level guard) + H1 sealed Doctor states + H2/H3 orb work.
5. D1/D2/D7 decided (Drift vault or the smaller JSON path) and D8's threshold record corrected.
6. PR-I dead-code sweep + PR-M nits.

## Track coverage note

Five tracks ran in parallel and all completed: safe-batch verification (Python 86/86, no regressions), open-item re-check (all 14 morning items still open), fresh stubs/dead-code scan (9 new minors N1–N9 + corrections), handbook-lens wiring (12 findings, incl. 3 corrections to how the handbook patterns apply), DB layer (headline: no SQL store exists; 8 majors, 4 minors). Overlaps were consolidated (N1 = Track 1's m9 caveat; N3 = Track 1's #97 nit; m11 = Track 4's EventChannel finding, extended). Spot-checks: one finding per track verified directly in the code (T1/T3: #97 line numbers — confirmed wrong as reported; T2: M1 1-read/0-write + m7 patch applies clean — confirmed; T3: `computeSeverity`/`gainAt` definition-only — confirmed; T4: amp-meter `setState` + Flat Curve zero-band drop — confirmed verbatim; T5: no sqlite in pubspec + sentinel save paths bypass `ensureLoaded` — confirmed).
