# Sovereign Tagger — Audit #7, Track 4: Cross-cutting (W2 leftovers + regression hunt)

**Head audited:** `94d604e` — `test(audit4): Ghost golden tool-selection eval + stable error shape (T6-M1/T6-m2) (#166)`
**Date:** 6 Dec 2026 (~21:20–21:50 CST)
**Mode:** READ-ONLY re-verification. No branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees created. `spider.py` / `updater.py` never opened (PR-M blocked). No open decision (D-item) decided. The 16 open handbook PRs and #147 (docs-only) not re-audited.
**Baseline:** audit #3's W2-11 (Q2) + W2-16 (Q10) — the two wave-2 builds not built in audits #3/#4/#5/#6 — plus the landed-fix regression surface of audits #4/#5.
**Read paths:** `gh api` blob/tree/PR reads (primary); the main clone's local `main` ref read via `git show main:<path>` / `git grep` only (clone sits on `fix/audit2-m4-base` `ad0e6dd`, never switched). No execution-risk flag tripped on this track. Two `exec` failures during the run were my own shell quoting errors (a `gh api --jq -r` flag misuse and a jq `//` quoting error), not flags — both recovered by re-running with corrected quoting; no retry of any flagged action occurred.

## Verdict: W2 leftovers CLOSED; 4 new MINOR regressions, 0 MAJOR, 0 Blockers

- **Part A — W2-11 (Q2): FIXED. W2-16 (Q10): FIXED.** Both audit #3 leftovers are closed at `94d604e`, with file:line evidence below.
- **Part B — Regression hunt across all 20 merges (#116 + #148–#166): 4 new MINOR findings, all introduced by the resume run itself** (T4-N1 #164, T4-N2 #151, T4-N3 #153, T4-N4 #149). One of them (T4-N1) is user-visible: a failed ReplayGain tag write now reports success. No previously-holding audit #2/#3/#4/#5 fix was found broken.
- **Part C — Closed-item spot-check: all hold.** SEC1/SEC2 CLOSED holds, C3 overturn confirmed (gate workflow never landed), D15 shape matches, M1 holds (line-shifted), B2 holds in the form landed, merge ledger fully verified.
- **Verification limits (stated, not worked around):** no checkout at `94d604e` exists on this VM, so `flutter analyze`, the Dart suite, and all on-device behavior are **unverifiable locally** — nothing below claims them. CI is the adjudicator: every one of the 20 merged heads shows **all check runs success** via `commits/<head>/check-runs` (docs PRs: 1 run; code PRs: 3 runs — `build` + Android debug arm64/x64; zero non-success runs across all 20).

## Part A — W2-11 (Q2) + W2-16 (Q10) verification

### W2-11 (Q2) — FIXED (PR #151, merged 18:08 UTC as `60f7e9d`, head `f71efe1`, CI 3/3 success)

Acceptance limbs (audit #3 §5 Q2 / local-model spec §7): extract a pure `buildWorkbenchFilterChain(...)` function; add Flat Curve guard tests + a SAVE PRESET widget test. All three hold at `94d604e`:

- **Pure builder exists:** `lib/workbench/workbench_filter_chain.dart` (179 lines) — `buildWorkbenchOperationFilters` at **:12**, `buildWorkbenchFilterChain` at **:119**, guard constant `workbenchEmptyChainError = "ERR: CHAIN BUILT NO FILTERS. Check op settings (all EQ at zero, no speed/reverb change)."` at **:9–10**. Flat-preset guard throw at **:97** (`if (eqFilters.isEmpty) throw StateError(workbenchEmptyChainError)`), whole-chain guard at **:177**. Zero hits for `buildChain`/`buildFilterChain`/`buildOperationChain` at `de0942a` (audit #5 §2) → the named `buildWorkbenchFilterChain` now exists.
- **Operative M2 guard test exists and asserts the guard:** `test/workbench/workbench_filter_chain_test.dart` (228 lines, **18 pure tests**: 13 in the `buildWorkbenchFilterChain flat-curve guard (Q2)` group + 5 in the `buildWorkbenchOperationFilters empty-op results` group). The first three tests assert `throwsA(isA<StateError>().having((e) => e.message, 'message', workbenchEmptyChainError))` for Flat Curve alone, Flat Curve + resample filter, and Flat Curve + loudnorm filter; further tests assert the non-flat ordering, Normalize-with/without-loudnorm, unknown-op, zero-band EQ, and fade-duration errors. The tests are operative, not vacuous: they call the pure function directly, which did not exist pre-fix, so they cannot pass on pre-fix code (the audit #3 complaint — "the added tests pass on pre-fix code" — is answered by construction).
- **Workbench calls the pure builder, not inline chain logic:** PR #151 replaced the 89-line inline `_filtersForOperation` switch in `lib/tabs/tab_workbench.dart` with a thin adapter calling `buildWorkbenchFilterChain` (patch verified). At `94d604e`: `_filtersForOperation` at **tab_workbench.dart:463** returns `buildWorkbenchFilterChain(...)` (**:467**); `_operationFilters` at **:498** returns `buildWorkbenchOperationFilters(...)` (**:502**); call sites at **:1229** (render path, with `resampleFilter` + `loudnormFilter`), **:1336** (`_chainFilters`, op-level + loudnorm insert for Normalize), **:1413** (`_buildTransformCommand`). `git grep` at `main` for `buildFadeFilter|buildMonoFoldFilter|buildParametricEqFilters|buildEqFilter|build15BandEqFilter` in `tab_workbench.dart` returns **zero hits** — all filter construction lives in the pure builder.
- **SAVE PRESET widget test exists:** `test/workbench_save_preset_test.dart` (182 lines, 4 `testWidgets`), all locating the button via `find.byKey(const ValueKey('workbench_save_preset'))` (**:93, :130–131, :145–146, :164–165, :176–177**) — saved-snackbar, held-write, rejected-write, and throwing-write cases.

### W2-16 (Q10) — FIXED (PR #159, merged 18:38 UTC as `b83d2f6`, head `132b4a1`, CI 3/3 success)

Acceptance limbs (audit #3 §5 Q10 / local-model spec §7): add `Key()` hooks to the grabber/workbench/settings controls under test and migrate finders to `find.byKey` file by file. Both hold at `94d604e`:

- **`find.byKey` now appears in the tests:** counted from the #159 diff — **98 `find.byKey` lines added, 0 removed, across 12 test files** (`config_change_resilience_test` 5, `doctor_state_test` 10, `eq15_contract_test` 13, `eq_save_recovery_test` 6, `forge_ghost_guess_test` 5, `ghost_proactive_overlay_test` 6, `sentinel_forge_handoff_test` 9, `tab_grabber_event_error_test` 3, `tab_grabber_lookup_cancel_test` 16, `updater_settings_test` 9, `whisper_download_test` 7, `workbench_save_preset_test` 9). Zero `find.byKey` hits at `de0942a` (audit #5 §2) → 98 at merge. Live check at `94d604e` (GitHub code search): **13 files** contain `find.byKey` — the 12 from #159 plus `test/widget_goldens_test.dart` (one `find.byKey(const Key('pcmWaveGolden'))` added by #162). Later PRs **added** keys and removed none (scanned the #160/#162/#163/#164 patches for `ValueKey`/`find.byKey` removals: none; #163 added `ValueKey('settings_reset_frame_baseline')`).
- **Controller fixes in place:** **25 `ValueKey` hooks added across 8 production files** in #159 — `tab_grabber.dart` 7 (incl. `grabber_cancel_lookup`, `grabber_link_field`, `_field`/`_toolButton` key params), `tab_forge.dart` 4 (`forge_ghost_use_this`, `forge_ghost_dismiss`, `forge_ghost_retry`, `forge_field_$key`), `eq_presets_screen.dart` 3 (`eq_discard`, `eq_save_preset`, `eq_band_$i`), `sentinel_screen.dart` 3 (`sentinel_confirm` ×2, `sentinel_hit_${hit.id}`), `settings_screen.dart` 3 (`settings_whisper_action`, `settings_check_ytdlp_update`, `settings_diagnose`), `ghost_memory_reset_button.dart` 3, `tab_workbench.dart` 1, `ghost_chat_overlay.dart` 1. All still present at `94d604e` (no later PR touches those lines — verified by scanning the #160/#162/#163/#164 patches).

## Part B — Regression hunt across all 20 merges

Method: every merged PR's full diff read via `gh api pulls/<n>/files` (saved under `~/workspace/tagger-prs/audit7/scratch/pr-<n>-files.json` + `pr-<n>.patch`). Holds checklist: audit #5 §2 holds list + audit #4 §1/§3(a)/§5 holds (PR-A–N-small, M1, B1 narrowed, B2 form-landed, M4, F1–FF10, S2/S3/S4/S5/S7/S8/S10/S11, Q1/Q3/Q4/Q5/Q7/Q9). Spot-checks concentrated on the holds each diff plausibly touches; where a hold is plausibly untouched by a diff it is recorded as "untouched by this diff, holds by inspection" — no full re-read is claimed where none was done.

### New findings (4 MINOR, 0 MAJOR)

#### T4-N1 — MINOR — #164: failed ReplayGain tag write now reports "TAGS WRITTEN ✓" (false success)

- **Introduced by:** PR #164 (T4C), `MainActivity.kt` `runAsync` consolidation.
- **Mechanism:** `writeTags`/`readTags`/`startRecording`/`stopRecording` were moved from per-call raw `Thread`s (which returned `result.error("TAG_ERROR", …)` on failure) into the shared `runAsync`, which returns `result.success(value)` for whatever the block returns — including `false`. `Id3Tagger.writeTags` returns `Boolean`, so a rejected write is now `success(false)`, not an error.
- **Why it bites:** the workbench ReplayGain path calls the channel directly and relies on throw-on-failure — `lib/tabs/tab_workbench.dart:253-258` at `94d604e`:
  ```dart
  await id3Channel.invokeMethod('writeTags', {'filePath': _selectedFilePath, 'metadata': metadata});
  if (!mounted) return;
  setState(() => _replayGainReport = "TAGS WRITTEN ✓\n$_replayGainReport");
  } catch (e) {
  ```
  The return value is ignored, so `success(false)` falls through to "TAGS WRITTEN ✓" while no tags were written. The Forge path is **not** affected — `TagIO._writeOnce` (`lib/core/tag_io.dart:41-44`) checks `ok == true` and returns `false` on refusal. `pcm_recorder.dart` is also unaffected (`start` returns `ok ?? false`; `stop` returns the nullable string; `readTags` always succeeded before too).
- **Fix shape:** make the ReplayGain call site check the return value (or route it through `TagIO.write`, which already checks the bool); alternatively have `runAsync`'s `writeTags` leg map `false` back to `result.error("TAG_ERROR", …)`. Device check: scan ReplayGain on a file whose tags cannot be written and confirm the report says "Tag Write Failed".

#### T4-N2 — MINOR — #151: `_loadPeaks` swallows all peak-extraction errors silently (new silent-failure shape)

- **Introduced by:** PR #151 (W2-11), `lib/widgets/waveform_studio.dart` (`_loadPeaks`):
  ```dart
  List<double>? data;
  try {
    data = await _extractPeaks(widget.filePath);
  } catch (_) {
    return;
  }
  ```
  A missing file, ffprobe failure, or any other extraction error now leaves the waveform silently empty with no log line. The previous behavior (unhandled async error) was worse for stability, so this is fail-soft — but it is a new silent-failure shape with zero diagnosability, the same shape audit #4 filed as S14 for the boot sweep.
- **Fix shape:** one line — `debugPrint` (or a status message) in the `catch` before returning.

#### T4-N3 — MINOR — #153: init guard set before the awaited init; a throw permanently disables the audio listener (latent)

- **Introduced by:** PR #153 (T4Q2), `lib/screens/main_shell.dart` (`AudioService.initializeGlobalListener`):
  ```dart
  if (_globalListenerInitialized) return;
  _globalListenerInitialized = true;
  await PlaybackFx.init(player);
  player.errorStream.listen(_onPlayerError); // + 7 more listeners below
  ```
  If `PlaybackFx.init` throws, the flag stays `true` while none of the 8 listeners were registered, and no retry path exists (the sole production call site runs once from `initState`). Pre-#153 the same throw also left no listeners, so this is a corner of the new guard rather than a behavior regression — but the guard now actively blocks a future retry call from repairing it.
- **Fix shape:** set the flag after the awaited init succeeds (or reset it in a `catch`).

#### T4-N4 — MINOR — #149: license checker does not enforce justification/reviewer on waiver entries (dormant)

- **Introduced by:** PR #149 (OSS5-A), `tools/check_license_waivers.py` (`load_waivers`).
- **Mechanism:** the D12 design requires waiver entries to carry exact PURL/path + license + justification + reviewer + expiry. The checker enforces exactly-one-of purl/path, license presence, and ISO-8601 expiry — but `justification` and `reviewer` are read with `.get(...) or ""` and never validated, so a waiver entry with both empty passes. The shipped `.license-waivers.json` has both fields populated, so nothing is wrong today — and the gate has **no live effect** until Glenn applies the workflow file (see Part C, C3), so this is dormant-only.
- **Fix shape:** require non-empty `justification` and `reviewer` in `load_waivers` (exit 2, like the other shape errors).

### Per-PR verdicts

| PR | Subject | Verdict |
|---|---|---|
| #116 | Git/CI-CD handbook (docs-only, README + PDF) | No regression found. Docs-only; no code touched. |
| #148 | S12 WebView session end + N3 tapjacking | No regression found. `dispose()` clears cache + cookies; `onPageStarted`/`onPageFinished` re-validate the host and set the error — verified sound: `build()` replaces `WebViewWidget` entirely with the PAGE UNAVAILABLE error UI when `_error != null` (`tagger_web_screen.dart`, body branch), and the `onPageStarted` path also nulls `_controller`, so the off-allowlist page is never rendered and no `loadRequest(stop)` call is needed. Manifest removes inert `requestLegacyExternalStorage` (the one-liner audit #4 recommended) and adds `HIDE_OVERLAY_WINDOWS`; `allowBackup="false"`, `networkSecurityConfig`, `usesCleartextTraffic="false"` untouched. S2 holds by inspection. |
| #149 | OSS5-A license gate (non-workflow files) | No regression found, except **T4-N4** (above). `.license-waivers.json` matches the D12 design exactly (2 entries: `pkg:pub/ffmpeg_kit_extended_flutter@0.6.2` GPL-3.0, Id3Tagger path LGPL-2.1-or-later; expiry 2027-06-06; Mutagen deliberately not waived). `LICENSES.md` §6 states the carve-out policy verbatim as designed. The workflow file did **not** land (Glenn-applies) — gate dormant. |
| #150 | T2A staged restore + rollback | No regression found. `_restoreAll` now delegates to `runStagedBackupRestore` (fail-closed ordering: version → payload validation → manifest verify → free-space preflight → snapshot → journal → apply → rollback on failure). Secrets-only-if-present invariant preserved in the moved `_applyBackupPrefs` (`vault_rollback.dart:500-508`). Rollback snapshot captures 4 store exports + 24 prefs keys + 4 secret keys; journal written `.tmp`+rename. Observation (not filed, D-T2-5 covers it): `recoverRetainedJournal` has no caller — a retained journal is manual-only, no boot-time auto-recovery, per the recorded D-T2-5 assumption. |
| #151 | W2-11 filter-chain extraction | **FIXED (Part A)**; new finding **T4-N2** (above). Op→filter mapping moved verbatim into the pure builder (verified by diff); no media-behavior change. |
| #152 | T4Q1 rotation/rebuild tests (test-only, 1 file) | No regression found. Test-only addition; no production code touched. |
| #153 | T4Q2 idempotent listener init | New finding **T4-N3** (above). Otherwise no regression: guard is a no-op second call; `SovereignAudioHandler.dispose()` stores + cancels the 5 subscriptions and `_init` re-checks `_disposed` after the await. M1 assignment line untouched by this diff. |
| #154 | T4Q3 device-result log (docs-only) | No regression found. D15 shape confirmed (Part C). README §8 qualified with a provenance footnote (QA-D13 option (a)). |
| #155 | DOC5-A S13 XOR-doc correction | No regression found. All present-tense XOR-as-live claims reworded to "removed in PR-L" / SOV2 across `.opencode`, `.blueprints`, `AGENTS.md`; historical phase-delta lines now read as removal history. No live-code change. |
| #156 | S14 boot-sweep failure surfacing | No regression found. `migrateLegacyTokens` return-type change is contained: only callers are `main.dart:34` (updated) and the migration tests (updated); `git grep` confirms no other caller. Failed keys persist under `secret_store_boot_sweep_failed_keys` and the Doctor screen injects the registry hit from that persistent state. |
| #157 | T2B manifest + schema versioning | No regression found. `buildVaultBackupManifest`/`verifyVaultBackupManifest` (`vault_backup.dart`) carry per-store `bytes` + `sha256`, `app_version`, `format_version`; restore verifies digests after decrypt and before any write, refuses with a per-store report; legacy (no manifest) restores with a warning; v1 warning is computed in `runStagedBackupRestore` and surfaced in the settings status line (`settings_screen.dart`: `Note: …` appended on success). Playlist `schemaVersion: 1` stamped, future versions refused. |
| #158 | OSS5-B handbook v1.1 placement (docs-only) | No regression found. Pack 10 carve-out annotation present verbatim at `docs/handbooks/README.md:41`; GPL posture consistent with `LICENSES.md` §6 and the waivers file. No contradiction introduced. |
| #159 | W2-16 find.byKey migration | **FIXED (Part A)**; no regression found. All changes additive (`Key()` hooks + finder migration); no production logic touched; later PRs added keys, removed none. |
| #160 | T2C KDF 600k + timestamped exports + free-space preflight | No regression found. `DEFAULT_PBKDF2_ITERATIONS` 250k→600k (`StorageBridge.kt:51`); decrypt honors the stored count (bounds 1,000–2,000,000 unchanged); native self-test updated to `SOV2:P:600000:`. `exportConfig` now returns the timestamped filename (`sovereign_config-YYYYMMDD-HHmmss.bin`, collision suffix `-2`, `-3` …) and the Dart side handles the `String?` return (null → error snackbar/status); "INDEXES ONLY" label added (T2-m2 labelling). Free-space preflight (2× backup) on both export paths; restore staging 2.2× (`(payloadBytes * 11 + 4) ~/ 5`, exact integer math). Observations (not filed): `autoImportConfig` now picks the newest `sovereign_config%.bin` by `DATE_MODIFIED DESC` (was the single fixed name) — same auto-import semantics, slightly wider surface, audit #5's stale-file-live-state note still applies; native `saveEqPreset`-adjacent `editor.apply()` + Dart `prefs.reload()` has a narrow race that can leave the Dart prefs cache stale until the next reload (UI unaffected — `eqGains.value` is set from the snapshot). |
| #161 | T2D golden fixtures + restore tests | No regression found. Fixtures synthetic only (`SAMPLE ANCESTOR A`), throwaway passphrase `golden-test-passphrase`, deterministic salt/IV, generator round-trips the encryption before writing. `isSupportedBackupVersion` now gates `_restoreAll` entry as well as inside `runStagedBackupRestore` (consistent, defense in depth). |
| #162 | T4A frame telemetry + golden tests | No regression found. `PcmWavePainter` moved verbatim out of `tab_workbench.dart` (paint logic identical, `super(repaint: bars)` and `shouldRepaint → false` preserved). `FrameTelemetry` is aggregate counters only — no per-frame list, no unbounded growth; surface set is bounded (`tabSurfaces` + `photos`/`boot`/`library`). M1 assignment line untouched by this diff (shown as context, unchanged). 4 golden tests added (`matchesGoldenFile` ×4). Observation (not filed): Photos `dispose()` hardcodes surface `'library'` — a transient telemetry mislabel only. |
| #163 | T4B RepaintBoundary + frame-baseline reset | No regression found. `PcmWaveView` wraps the `CustomPaint` in a `RepaintBoundary` (T4-M3 fixed as specified); workbench call site is a 2-line swap to `PcmWaveView(_waveBars)`. RESET FRAME BASELINE button is additive. |
| #164 | T4C perf hygiene (EQ batch, executor, trim, timeouts, benchmarks) | New finding **T4-N1** (above — the one user-visible regression). Otherwise no regression: EQ native batch preserves the Dart fallback + restore logic (test assertion change tracks the real error text, not a weakening — the failure snackbar is still asserted); raw `Thread` → cached daemon pool with `shutdown()` in `onDestroy` (equivalent lifecycle); `MemoryPressure.releaseCaches` additive; `pumpAndSettle` calls gained 10 s timeouts. `TagIO`/`pcm_recorder` callers verified unaffected by the `runAsync` change (see T4-N1). |
| #165 | T5A limit clamp 1–50 | No regression found. T5-Q8R closed: `_clamp_search_limit` applied at the `search_media` entry before `_search_media_impl`, so both the `ytsearch{limit}:`/`scsearch{limit}:` target and the result slice see the clamped value; non-integer coerces via `int()` or falls back to 15; M4 cancel path (`active_jobs`, `_run_cancellable`) untouched. |
| #166 | T6A Ghost golden eval + stable error shape | No regression found. `ghost_brain.dart` changes are purely additive `errorCode`/`errorId` on 13 existing error replies (routing regexes/branches untouched); RRF usage (`ghost_brain.dart:2621` region) untouched. |

### Holds spot-checked as untouched by the diffs (holds by inspection)

- **M4 (bridge cancel):** only #165 touches `bridge.py`, and its sole production hunk is the clamp at the `search_media` entry; `active_jobs` / `_run_cancellable` / `get_formats` cancel paths untouched.
- **S2/S3/S4/S5/S7/S8/S10/S11:** no diff touches `network_security_config.xml`, `secure_redirect.dart`, `embedding_model.dart`, `whisper_model.dart`, `whistle_model.dart`, `dart_spider.dart`, `cloud_pcloud.dart`, `proguard-rules.pro`, or the `clearPassword` region of `StorageBridge.kt` (#160's StorageBridge hunks are `exportConfig`/`getFreeSpaceBytes`/`autoImportConfig`/self-test only). #148's manifest change is the inert-flag removal + one permission.
- **F1–FF10 (media):** no diff touches `video_dsp_builders.dart`, `ffmpeg_executor.dart`, `media_forensics.dart`, `media_probe.dart`, `speech_to_text.dart`, or `tab_pipeline.dart`. #151's chain refactor preserves the op→filter mapping verbatim (verified by diff); the T3-M1 faststart gap, T3-M3 Range/resume gap, T3-M4/T6-m3 watchdog gap, and T3-MAJ1 ThumbnailRepository gap remain exactly as filed (Stream B blocked — not re-filed here).
- **B1 (narrowed):** `whisper_model.dart` / `speech_fallback.dart` untouched by all 20 diffs; Settings download + on-demand fetch still landed; model still unbundled (141 MB) and no `job_id` shape — T6-M3 carried, Stream B blocked.
- **Q1/Q3/Q4/Q5/Q7/Q9 closures:** test files touched only by finder migration (#159) and the EQ-batch mock update (#164, assertion text tracks the real error string); no closure re-opened.
- **PR-A–N-small:** `vault_backup.dart` / `settings_screen.dart` changes preserve the four-store backup shape; `ghost_brain.dart` RRF region untouched; `flushNow` / lifecycle persist paths in `main_shell.dart` untouched (only additive telemetry/listener lines).
- **Workbench queue:** `workbench_queue.dart` untouched by all 20 diffs; T4-M3-adjacent code re-checked via #162/#163 (above).

## Part C — Closed-items spot-check

| Item | Verdict | Evidence at `94d604e` |
|---|---|---|
| SEC1/SEC2 CLOSED | **Holds** | Zero live-code hits for `0x53`, `LEGACY_PHASE38_SECRET`, or any XOR fallback in `lib/` + `android/`. Code search: `0x53` → 9 hits, all docs (`SECURITY.md`, `README.md`, `.blueprints/ROADMAP.md`, `.blueprints/CURRENT_STATE.md`, `.blueprints/SESSION_HANDOFF.md`, `docs/remote-audit-2026-11-11.md`, `docs/adversarial-audit-2026-12-04.md`) + the rejection-test fixture `test/backup_crypto_test.dart:23` (`bytes.map((b) => b ^ 0x53)`). `LEGACY_PHASE38_SECRET` → 5 hits, all docs. The one `XOR` code-search hit on `lib/tabs/tab_forge.dart` is a substring false positive on `fixOriginal` — verified by two methods (contents API fetch: zero `xor` case-insensitive hits in the 1,335-line file; `git show main:… | grep -ci xor` = 5, all `fixOriginal`). Boot sweep present (`lib/main.dart:32`). |
| C3 OVERTURNED | **Holds (confirmed as not-landed)** | The merged gate keeps `severity: "HIGH,CRITICAL"` only in the PR-body draft and in `LICENSES.md` §6 prose ("Trivy … `severity: HIGH,CRITICAL`, report-only JSON"). **No `license-sbom-gate.yml` exists in the tree** — `.github/workflows/` contains only `android-native.yml` and `dart.yml` — so the workflow never landed (Glenn-applies) and there is no landed line to confirm. Track 3 owns the gate verdict; this confirms the line is present in the policy prose and absent only because the workflow file itself did not land. |
| D15 DECIDED | **Holds (shape matches)** | `docs/qa/runs/2026-12-06_example.json` is one JSON file per run at `docs/qa/runs/<date>_<sha>.json`, with the v1.2 M15 fields verbatim (`timestamp_utc`, `suite_name`, `device_model`, `android_api`, `git_sha`, `cold_start_ms`, `peak_rss_mb`, `status: "pass"`) plus the decided extensions (`schema_version`, `test`, `evidence`, optional `device_serial`/`note`). It is explicitly a template (`git_sha: "example"`, note "EXAMPLE — not a measured run"), and `docs/qa/README.md` documents the format, the `<date>_<sha>` naming, append-only history, and the `pass \| fail \| flaky \| quarantined` enum. Track 1 owns the T4Q3 verdict; this confirms only the D15 shape. (Not the audit #6 amendment's `.jsonl` recommendation — the decided JSON-per-run shape is what landed.) |
| M1 HOLDS | **Holds (line-shifted)** | Single assignment `SentinelStore.isHeavyOperationActive = heavyOperationActive;` now at `lib/screens/main_shell.dart:1175` (was :1162 at `de0942a`; +13 lines from the #153/#162/#164 edits). `grep -c` for the assignment = 1; extracted fn `heavyOperationActive()` at :75 (was :73); read at `ghost_world.dart:715` untouched. Audit #4's coordinator correction stands. |
| B2 HOLDS in the form landed | **Holds** | All 8 orientations mapped in `android/app/src/main/kotlin/com/sovereigntagger/ExifOrientation.kt:14-20` (7 named transforms + `else -> null` for NORMAL/UNDEFINED). Still legacy `android.media.ExifInterface` (import at :8) — the D2 AndroidX migration is still open (T3A not built, Stream B blocked); the T3-MAJ1 precision gap (no central ThumbnailRepository) is Track 2's, not re-filed here. |
| Merge ledger | **Holds, no discrepancy** | All 20 PRs show `state: closed`, `merged: true` via `gh api` — #116 (head `6d37b1d`, merged 2026-12-06T14:50:25Z) and #148–#166 (heads `40fcd88` … `6585d0d`, merged 16:45–21:30 UTC 6 Dec 2026). Main is `94d604e` (`94d604edabc405acd2f2806595c2a5b6c3f5c664`, commit message `test(audit4): Ghost golden tool-selection eval + stable error shape (T6-M1/T6-m2) (#166)`). Every head's check-runs are all `success` (docs PRs 1 run, code PRs 3 runs). Open PRs: 17 total = #147 (draft, docs-only, out of scope) + 16 handbook drafts (#117, #132–#146). **Zero open code PRs.** |

## Decisions carried (still open, not decided here)

D-T2-1 (D2D posture), D-T2-2 (Argon2id vs PBKDF2-600k — 600k built, Argon2id not), D-T2-3 (media bundling; "INDEXES ONLY" labelling built), D-T2-4 (free-space numbers — 2×/2.2× built as the plan's shape), D-T2-5 (staging scope — prefs-snapshot minimum built, no boot-time auto-recovery), D-T2-6 (golden fixtures — synthetic only, throwaway passphrase, built), D11-a/b (gate SHAs / checkout v7), D12-a/b/c/d (checker vs Rego, trigger, Mutagen waive-or-pin, annotation wording), D2 (AndroidX ExifInterface), D3 (batch grant extension), QA-D12 (device serials — `ZT4222BMWN` already in `COLD_START.md:28`, recorded in the example), QA-D13 (README §8 — qualified, option (a), per #154), QA-D14/D16 (rotation device scope / build order), T6-M2/T6-M3 + T3-M3/T3-M4 (Stream B blocked), C1–C4 (workflow-gated, Glenn-applies), S9/S15 (standing). None re-litigated.

## Counts

- Part A: W2-11 **FIXED**, W2-16 **FIXED** (2/2 audit #3 leftovers closed).
- Part B: 20/20 merged PR diffs read. **4 new MINOR findings** (T4-N1 #164, T4-N2 #151, T4-N3 #153, T4-N4 #149); **0 MAJOR, 0 Blockers**; no previously-holding fix found broken.
- Part C: 6/6 spot-checks hold (SEC1/SEC2, C3, D15, M1, B2, merge ledger).
- CI (supporting evidence only): 20/20 heads all-success; 0 non-success check runs.
- Flags tripped: **none** on this track.

## Evidence pointers (scratch, not deliverables)

- PR file lists + patches: `~/workspace/tagger-prs/audit7/scratch/pr-<n>-files.json`, `pr-<n>.patch` (n = 116, 148–166); tree snapshot `tree-94d604e.json`; open-PR list `open-prs.json`.
- Key files fetched at `94d604e`: `w2-11-chain.dart`, `w2-11-chain-test.dart`, `w2-11-save-preset-test.dart`, `cur-vault_rollback.dart`, `cur-check_license_waivers.py`, `cur-lib_screens_main_shell.dart`, `cur-lib_tabs_tab_forge.dart`, `cur-docs_qa_runs_2026-12-06_example.json`, `cur-android_app_src_main_kotlin_com_sovereigntagger_ExifOrientation.kt`.
