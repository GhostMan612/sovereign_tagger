# Sovereign Tagger — Adversarial Audit #7: Re-Verification vs Main 94d604e

**Repo:** GhostMan612/sovereign_tagger · **Head:** `94d604e` (`test(audit4): Ghost golden tool-selection eval + stable error shape (T6-M1/T6-m2) (#166)`, 6 Dec 2026 21:30 UTC)
**Date:** 6 Dec 2026 (~21:17–21:50 CST) · **Mode:** READ-ONLY re-verification. No branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees created. No workflow edits. `spider.py`/`updater.py` never opened (PR-M blocked). No open decision (D-item) decided — all recorded as still open.
**Approved by:** Glenn, 6 Dec 2026 ~21:16 CST (tapped option in the Tagger side chat).
**Baseline:** audits #4 and #5, both run against `de0942a`, both NOT RECONCILED; audit #6 QA v1.2 delta (0 new findings). 20 merges landed since the baseline: #116 + #148–#166, zero open code PRs.
**Tracks:** T1 Backup lens · T2 Audit #4 re-verify · T3 Security/OSS · T4 Cross-cutting (W2 leftovers + regression hunt).
**Track reports:** `~/workspace/tagger-prs/audit7/track-reports/track1-backup.md`, `track2-audit4.md`, `track3-security-oss.md`, `track4-crosscutting.md`. Evidence copies (API-fetched files at `94d604e`): `~/workspace/tagger-prs/audit7/evidence/94d604e/`.

## §1 — Verdict: NOT RECONCILED — do not green-light

The resume run closed a lot — but not everything, and it introduced 4 new minor regressions of its own.

| Scope | Baseline | FIXED | PARTIAL | STILL OPEN |
|---|---|---|---|---|
| Audit #4 MAJOR | 7 | 4 | 0 | 3 |
| Audit #4 MINOR | 32 | 12 | 2 | 18 |
| Audit #5 MAJOR | 5 | 4 | 1 | 0 |
| Audit #5 MINOR | 9 | 5 | 3 | 1 |
| Audit #5 INFO | 1 | 0 | 0 | 1 (still true) |
| Audit #3 carried MAJOR (Q2, Q10) | 2 | 2 | 0 | 0 |
| Audit #3 carried MAJOR (C1–C4, workflow-gated) | 4 | 0 | 0 | 4 |
| **New regressions (this audit)** | — | — | — | **4 MINOR, 0 MAJOR, 0 Blockers** |

**Fixed majors (8):** T4-M1 (frame telemetry), T4-M2 (golden tests), T4-M3 (RepaintBoundary), T6-M1 (Ghost golden eval), T2-M2 (manifest + SHA-256), T2-M3 (v1 silent skip + playlist version), T4Q-M1 (rotation/rebuild tests), T4Q-M2 (device-result log) — plus Q2 + Q10, the two audit #3 leftovers blocked since audits #3–#6.
**Still-open majors (3, all Stream B):** T3-MAJ1 (ThumbnailRepository), T6-M2 (model-download read timeout), T6-M3 (Whisper `job_id` shape). Stream B built nothing — blocked at its first `git fetch` by an execution-risk flag.
**Partial majors (1):** T2-M1 (staged restore: in-process rollback complete; process-death atomicity missing — no boot hook for `recoverRetainedJournal()`).
**Partial items that matter most:** #149 OSS5-A — the license-gate workflow file never landed, so the SBOM gate is designed, coded, tested, and policy-documented but **unwired: no SBOM is generated, no Trivy run happens, no artifact is produced**. N6 is PARTIAL for the same reason.
**New regressions (4 MINOR, all introduced by the resume run itself):** T7-R1 init guard set before async init (#153 — silent permanent audio deafness on a throw); T7-R2 failed ReplayGain tag write reports "TAGS WRITTEN ✓" (#164 — user-visible false success); T7-R3 `_loadPeaks` swallows all peak-extraction errors silently (#151); T7-R4 license checker does not enforce justification/reviewer on waiver entries (#149 — dormant until the gate lands).

**What would change the verdict:** (1) Stream B builds (T3A/T3D/T3B/T3C/T6B) — needs Glenn's go-ahead on the flagged fetch/merge action or laptop execution; (2) Glenn applies the license-gate workflow file (closes #149/N6, unblocks the Mutagen PURL D12-c); (3) T2-M1 limb 3 — boot hook for `recoverRetainedJournal()` (D-T2-5 leg); (4) the 4 new minor regressions fixed; (5) the partial limbs (T2-m5 widget shell, T4Q-m3 `detached` branch, T2-m2 bundling decision, blur Moto G numbers); (6) C1–C4 workflow-gated items applied by Glenn; (7) the Moto G device legs in §9 run on Glenn's side. The 16 handbook PRs + #147 (docs-only) are out of this audit's scope; their merge + the deferred REPO_STATE refresh remain pending separately.

**Verification limits (stated, never claimed):** no checkout at `94d604e` exists on this VM (the stream-d worktree was removed in the resume-run cleanup), so the Dart suite, `flutter analyze`, and all on-device behavior are **unverifiable locally** — nothing below claims them. The Python suite was not re-run (audit #5's 116-test pass on `de0942a` stands as the last run). CI is the adjudicator: every one of the 20 merged heads shows all check-runs success (docs PRs 1 run, code PRs 3 runs — `build` + Android debug arm64/x64; zero non-success runs). Track 1 notes 3 `cancelled` Android-debug runs on its 7 merge commits — superseded runs, not failures. Local test counts quoted below (e.g. 11/11 goldens, 20/20 Ghost eval) are as reported in the merged PR bodies, not re-run here. No execution-risk flag tripped on any track.

---

## §2 — Audit #4 re-verification (baseline: 7 MAJOR, 32 MINOR vs de0942a)

### §2.1 Majors — 4 FIXED / 3 STILL OPEN

| ID | Verdict | Evidence at 94d604e |
|---|---|---|
| T4-M1 frame telemetry | **FIXED** (#162) | `lib/core/frame_telemetry.dart` (new; `SchedulerBinding` timings, 16 ms jank budget, per-surface stats, `summary()`/`reset()`); wired `lib/main.dart:27`, `lib/screens/main_shell.dart:1177,1220`, `lib/screens/photos_screen.dart:83`; Doctor baseline at `lib/screens/settings_screen.dart:2387` + RESET button `:2351–2359`. Tests: `test/frame_telemetry_test.dart` (7 tests). Device leg (Moto G frame profile) still owed. |
| T4-M2 golden tests | **FIXED** (#162) | `test/widget_goldens_test.dart` (4 tests: wave view, Photos tile, Library row, Doctor screen) + 4 checked-in goldens (3,697–11,175 B). PR body: 11/11 passed without `--update-goldens`; a deliberate one-bar regression failed the wave golden (0.08% / 386 px diff). Caveat (PR body, not a failure): goldens built on local Flutter 3.47.7 vs CI's newer stable — regenerate on CI's Flutter if rendering drift ever fails them. |
| T4-M3 RepaintBoundary | **FIXED** (#163) | Inline `_PcmWavePainter` `CustomPaint` (was `tab_workbench.dart:1880`) is gone; `tab_workbench.dart:1856` renders `PcmWaveView(_waveBars)`, and `lib/widgets/pcm_wave_view.dart` wraps the `CustomPaint` in a `RepaintBoundary`. Test asserts the ancestor (`test/workbench_render_test.dart`). Device leg (repaint-rainbow / frame profile) still owed. |
| T6-M1 Ghost golden eval | **FIXED** (#166) | `test/ghost_tool_eval_test.dart`: 12 intent fixtures (grabSearch, grabDownload, grabThenForge, forgeExtractMetadata, forgeFindLyrics, forgeAcrIdentify, forgeFullAuto, workbenchWhisper, workbenchReplayGain, playSemanticVibe, inspectMedia, auditLossless) + 2 deliberate mis-route tests. Runs in CI. PR body: 20/20 locally; eval + 5 neighbouring Ghost suites 131/131. |
| T3-MAJ1 ThumbnailRepository | **STILL OPEN** | No `ThumbnailRepository` (zero hits in the tree). `StorageBridge.kt`: `loadPhotoThumbnail` `:353–369` — raw `loadThumbnail` at `:359` (null `CancellationSignal`, bare catch `:360`), fallback `:363` rotates only on the fallback leg; `loadArtwork` `:509–544` — raw `loadThumbnail` at `:515`, MMR fallback `:522–531` with **no rotation on either leg**; zero `CancellationSignal` hits in the file; `storage_client.dart:142,166` still default 256 (not 512); no `(uri, dateModified, size)` cache keys; zero thumbnail tests. Stream B unbuilt. |
| T6-M2 read timeout | **STILL OPEN** | `whisper_model.dart:68` (`connectionTimeout` 20 s), `whistle_model.dart:61` (25 s), `embedding_model.dart:366` (30 s), pCloud `_call` 30 s — `connectionTimeout` only; chunk loops unbounded (`await for (final chunk in response)`). A stalled transfer after connect still hangs forever on all three model paths. Stream B unbuilt (PR-T3C). |
| T6-M3 Whisper `job_id` | **STILL OPEN** | `speech_to_text.dart:193` — `transcribeToSrt` still returns `Future<String>`, synchronous in-flight; zero `job_id`/`jobId` hits in the file. `cancel()` (`:169`) only cancels the in-flight job via `FFmpegExecutor.cancelCurrent`. Stream B unbuilt (PR-T6B). |

### §2.2 Minors — 12 FIXED / 2 PARTIAL / 18 STILL OPEN

**FIXED (12):**
- **S12** (#148): `tagger_web_screen.dart` — `dispose()` override `:43–45` (`clearCache()` + `clearCookies()`); `onPageStarted` `:90–93` / `onPageFinished` `:110–113` re-validate via `_isApprovedHost` and null the controller on mismatch. Device leg still owed.
- **S13r** (#155 DOC5-A, **not** SEC4-A — see §8): `.opencode/agents/sovereign-library-widget.md:87` now "Backup/Restore (SOV2 AES-256-GCM encrypted JSON)", `:107` notes legacy XOR `0x53` removed in PR-L.
- **S14r** (#156): `secret_store.dart` — `migrateLegacyTokens` returns `({migrated, failed})`; failures persist under `secret_store_boot_sweep_failed_keys`; `main.dart:32–38` records them; Doctor injects the hit in `_runDoctor` (`settings_screen.dart:1150–1165`). Seam deviation (not a failure): injection is via `DoctorPatchId` in `_runDoctor`, not the `DoctorState` sealed variant the plan named. Device leg still owed.
- **N3** (#148): `MainActivity.kt:93–97` — `setHideOverlayWindows(true)` + `filterTouchesWhenObscured = true`; manifest `:24` `HIDE_OVERLAY_WINDOWS`. `requestLegacyExternalStorage` gone (0 hits). Device leg still owed.
- **T5-Q8R** (#165): `bridge.py:393–398` `_clamp_search_limit` (1–50, non-integer → 15), applied at `search_media` entry so both `ytsearch{limit}:` and `scsearch{limit}:` see only the clamped value. Tests: `test/python/test_bridge_input_boundaries.py`.
- **T6-m2** (#166): `GhostReply.errorCode/errorId` (`ghost_brain.dart:24–33`); 6 stable codes with ID echo; 6 eval tests assert each code + echo.
- **T4C's six** (#164): benchmark harness (`test/benchmark_test.dart`, 4 benchmarks, CI — frame-record 20k, EQ-gain 5k, 256-dim cosine 10k, sentinel JSON 500; no startup-time benchmark, plan listed it); onTrimMemory widened (`memory_pressure.dart` + `main_shell.dart:1214–1215` Dart observer → `MemoryPressure.releaseCaches()`; note: native `MainActivity.onTrimMemory` still EmbeddingGemma-only); 0 bare `pumpAndSettle()` (10 sites, all 10 s timeout); EQ one native `saveEqPreset` call (`playback_fx.dart:143–175`, native writes the same `FlutterSharedPreferences` keys); raw Thread → shared executors (only factory lambdas remain); analyze `--no-fatal-infos` **CLOSED BY DECISION** (KEEP recorded in PR #164 body; `dart.yml` unchanged; the `whisper_download_test.dart:11` `deprecated_member_use` footnote could NOT be confirmed — line 11 is the crypto import).

**PARTIAL (2):**
- **Animated blur (T4 minor)** (#163): PR #163's own verification found **no `BackdropFilter` / `ImageFilter.blur` anywhere in `lib/`** — the audit's premise was wrong; the animated per-frame cost is the CyberBackdrop itself (animated scene art + live GPU shader at 30 fps). Nothing deleted on speculation (correct). Measurement harness exists (T4A Doctor baseline + RESET + `ANIMATED CYBER BACKDROP` toggle, Moto G ON/OFF procedure in the PR body). **Missing limb:** the Moto G before/after numbers — explicitly "NOT yet run", Glenn-side.
- **N6 (OSS Pack 9 gate)** — PARTIAL, Track 3's verdict (§3): policy + checker + waivers landed; no CI gate exists (workflow file never landed).

**STILL OPEN (18):** S6py (PR-M blocked, `spider.py` not opened, no merged PR touched it); N1 (pCloud implicit flow verbatim, `cloud_pcloud.dart:24,45–52,57–76`); N2 (0 `BiometricPrompt` / `setUserAuthenticationRequired` hits repo-wide); N4 (tag pins, M7, no `paths:`/`concurrency:` in `dart.yml`, no secret/SBOM gates); N5 + T4-16KB gate (0 `readelf` hits; android-native.yml's ABI step lists `.so` files but asserts nothing about `p_align`; 1 Feb 2027 Play deadline re-checked via web search 6 Dec — still live); T3-M1 (4 copy branches, no `+faststart`); T3-M2 (artwork bytes as-is, `Id3Tagger.kt:86`, no cap); T3-M3 (no Range, `.part` deleted on cancel and failure, no disk check — `getFreeSpaceBytes` exists but is used only for backup export); T3-M4 / T6-m3 (no FFmpeg watchdog; `ffmpeg_executor.dart` `_drain` still awaits `session.executeAsync` with no timeout; `durationMs` progress-only); T3-M5 (no abort-latency / PCM-MD5 tests; cancellation tests still pre-launch only); T3-M6 (`MIC` at `PcmRecorderBridge.kt:56`); T3-M7 (0 `Silero`; `VAD` hits docs-only); T3-M8 (in-memory `_queue`, `tab_pipeline.dart`, no persistence); T3-M9 (`.srt` deleted in `finally`, `speech_to_text.dart:188`); T6-m1 (`exportTextToDownloads` / `exportConfig` — unchecked `update()`, no row delete, no `.tmp`; precision: photo export paths already check + delete on failure, pre-audit-#4 hardening); T4-JSON costs (measured only via `benchmark_test.dart`; no rewrite, no Drift; PR-N still Glenn's call).

---

## §3 — Audit #5 re-verification (baseline: 5 MAJOR, 9 MINOR, 1 INFO vs de0942a)

### §3.1 Majors — 4 FIXED / 1 PARTIAL

| ID | Verdict | Evidence at 94d604e |
|---|---|---|
| T2-M1 staged restore + rollback | **PARTIAL** (#150) | Limbs (1), (2), (4) FIXED: `runStagedBackupRestore()` (`lib/core/vault_rollback.dart:579`) orders version gate → payload validation → manifest verification → free-space preflight (`:641`) → `captureRollbackSnapshot` (`:671`) → `writeRollbackJournal` (`:688`) → apply; nothing written before snapshot + journal; snapshot covers 4 stores + 23 prefs keys + 4 secret keys; on failure the in-memory snapshot is restored and the journal retained with its path returned; UI surfaces it (`settings_screen.dart:767`); on success the journal is deleted (`:739`). Tests: `test/settings_restore_test.dart:283` group (success deletes journal, store failure after settings write rolls everything back, corrupt payload refuses before any write, snapshot failure aborts, v1 applies settings only, absent stores roll back to absent, retained journal recovers pre-restore state). **Limb (3) PARTIAL:** `recoverRetainedJournal()` (`vault_rollback.dart:415`) has **zero production call sites** — only the test calls it — so no boot hook; a mid-restore process death needs a manual recovery path. And the journal deliberately omits secrets, so a death after a secret write is unrecoverable from the journal (in-process rollback is full; journal-based recovery is not). Same partial the PR-T2A body itself disclosed. Built shape (recorded, not a missing limb): validates-then-applies-in-place with rollback, not literal staging-copies-plus-swap. |
| T2-M2 manifest + SHA-256 | **FIXED** (#157) | `vault_backup.dart:140` `vaultBackupManifestFormatVersion = 1`; `:157` `buildVaultBackupManifest()` emits `format_version`, `app_version`, `created_at`, per-store `bytes` + `sha256`; `:187` `verifyVaultBackupManifest()` recomputes digests, per-store errors including "store not in the manifest". `_backupAll` stamps it (`settings_screen.dart:656-660`). Restore verifies digests after decrypt and before any write; mismatch returns `failed: ['Sentinel index digest mismatch']`, nothing written (test-asserted `:555`). Legacy backups (no manifest) still restore with warning `'Legacy backup — no integrity manifest; digests not verified.'` (test-asserted `:583`). |
| T2-M3 v1 silent skip + playlist version | **FIXED** (#157) | v1 warning added (`vault_rollback.dart:635`); UI appends warnings to the success status (`settings_screen.dart:759-761`); test-asserted (`:606`, `:417`). Playlists: `playlists.dart:131` `schemaVersion = 1`, export stamps it, import refuses future/non-integer versions (test-asserted `:631`, `:667`). **Known mid-build find confirmed in place:** `isSupportedBackupVersion` (`vault_rollback.dart:64-65`) refuses everything but 1/2 in both the orchestrator and `_restoreAll` (test-asserted `:867`, `:906` — 0, 3, 999, `'2'`, `null` all refused). |
| T4Q-M1 rotation/rebuild tests | **FIXED** (#152, host tests; device leg still owed) | `test/config_change_resilience_test.dart` (602 lines): workbench (2 jobs + chain + EQ survive size flips + re-pump; amp listener exactly-once across rebuilds; sensitivity control proving a build-added listener duplicates); Library (search text survives); Photos grid (tile state survives); Orb (overlay state survives rotation + lifecycle + re-pump); duplicate-collector assertion (amp-listener exactly-once + build-listener sensitivity control). Dark-mode limb N/A by design (single hardcoded dark theme). Device acceptance (Moto G rotation on all four surfaces + kill-from-recents restore) still owed. QA-D14 open. |
| T4Q-M2 device-result log | **FIXED** (#154, repo side; first measured run still owed) | `docs/qa/README.md` + `docs/qa/runs/2026-12-06_example.json` in the **D15-decided shape**: one JSON file per run at `docs/qa/runs/<date>_<sha>.json`; v1.2 M15 fields verbatim (`timestamp_utc`, `suite_name`, `device_model`, `android_api`, `git_sha`, `cold_start_ms`, `peak_rss_mb`, `status`) + extensions `schema_version`/`test`/`evidence` marked as such; status `pass \| fail \| flaky \| quarantined`; 24h flake SLA cited from QA v1.2 for flakes only, D13/QA-R1 retained for red builds generally. Example file is explicitly a template (`git_sha: "example"`). `README.md:321–330` §8 table **qualified** with a provenance footnote at `:332` (numbers are "the last *claimed* baseline", not a measurement). `docs/qa/runs/` holds only the example file — **no measured run exists**; first Moto G run still owed. QA-D11 closed repo-side (format now has `timestamp_utc` + `suite_name`). |

### §3.2 Minors — 5 FIXED / 3 PARTIAL / 1 STILL OPEN

- **T2-m1** — **FIXED** (#160): `DEFAULT_PBKDF2_ITERATIONS = 600000` (`StorageBridge.kt:54`); new backups `SOV2:P:600000:`; old backups still decrypt at stored count (bounds 1,000–2,000,000, legacy 10k path retained); native self-test updated. 600,000 is the Glenn-decided count as built (OWASP floor); D-T2-2's Argon2id half remains open.
- **T2-m3** — **FIXED** (#160): `uniqueBackupFileName()` (`StorageBridge.kt:1244-1253`) — `sovereign_config-yyyyMMdd-HHmmss.bin` with `-2`/`-3` suffix on collision; `exportConfig` returns the name; `autoImportConfig` now picks the newest `sovereign_config*.bin` by recency.
- **T2-m4** — **FIXED** (#160): `getFreeSpaceBytes` (`StorageBridge.kt:1291-1297`, `StatFs.availableBytes`) + `StorageClient.getFreeSpaceBytes()`; backup refuses below **2×** encrypted payload bytes, restore staging below **2.2×** decrypted payload bytes (`(payloadBytes * 11 + 4) ~/ 5`), both fail-closed (query failure refuses too), before any write. Thresholds as built (D-T2-4). Device leg (nearly-full-disk refusal) still owed.
- **T2-m2** — **PARTIAL** (#160, label only): backup section now states `"INDEXES ONLY — SETTINGS, EQ, QUEUE AND VAULT INDEXES. MEDIA FILES ARE NOT INCLUDED."` (`settings_screen.dart:2587`). Payload unchanged (4 stores + settings/EQ/queue; queue holds paths, not bytes); media, thumbnails, artwork, lyrics sidecars still not backed up; restores still do not report dangling paths. Bundling itself is D-T2-3, Glenn's call — **STILL OPEN**.
- **T2-m5** — **PARTIAL** (#161): fixtures committed (`golden_backup_v1.json` 492 B, `golden_backup_v2.json` 4,233 B, `golden_backup_v2.sov2` 5,724 B, all <50 KB, synthetic data only, throwaway passphrase `golden-test-passphrase`, deterministic salt/IV, generator round-trips the encryption); tests cover golden v1/v2 restore, v1→v2 upgrade, future version 999 refusal, wrong-passphrase (AEAD tag mismatch), 1-byte bit-flip digest refusal, v1 skip-warning, version-gate units. **Missing limb:** `_restoreAll()` the UI method itself still has **zero widget coverage** (file picker, passphrase prompt, status-line sync untested — as the PR-T2D body discloses); the `.sov2` fixture's real decrypt round-trip was verified only by the generator on the builder's VM — Moto G on-device decrypt still owed.
- **T2-m6** — **STILL OPEN** (D-T2-1, Glenn's call): rules files untouched (same three exclusions); the four store files still transfer via D2D in plaintext while GhostMemory history, settings, EQ, queue, and credentials do not; posture still **undocumented anywhere** (no D2D mention in README, settings screen, or docs/qa/README.md).
- **T4Q-m1** — **FIXED** (#153): `initializeGlobalListener` guard (`main_shell.dart:141` `_globalListenerInitialized`, `:231` second init is a no-op); test asserts exactly-once delivery across a second init. See T7-R1 (§6) for the guard-placement regression this same PR introduced.
- **T4Q-m2** — **FIXED** (#153): `SovereignAudioHandler` stores all 5 subscriptions (`audio_handler.dart:42,70,104,109-112`), idempotent `dispose()` (`:51-57`); test asserts single delivery across two handlers + dispose cancels (5 → 0).
- **T4Q-m3** — **PARTIAL** (#152 item 5): test `'detached persist restores playlist and chains'` exists (`config_change_resilience_test.dart:557`) — playlist persist-via-`flushNow()` + reload round-trips. **Missing limbs:** `AppLifecycleState.detached` is **never driven in any test** (the word appears only in the test name); chains are verified from a **hand-written prefs value**, not the real persist path; the `detached` branch itself (`main_shell.dart:1206-1211`) is never exercised.

### §3.3 INFO — T2-i1 still true

Argon2id does not exist in the repo: repo-wide code search, 0 hits. No Bouncy Castle, no libsodium JNI, no KDF beyond platform `PBKDF2WithHmacSHA256`. D-T2-2 remains open.

### §3.4 Handbook-brief corrections (audit #5 §3) — re-checked, not re-filed

- **C2 OVERTURNED — still holds:** `allowBackup="false"` + both rules files exist and are referenced; Tagger does not have the D2D hole.
- **C4 gap (2) NARROWED — now fully closed in substance:** at `de0942a` 3 of 4 stores were versioned (playlists the exception); at `94d604e` all four stores carry a schema version **and** the envelope carries a manifest with `format_version`, `app_version`, `created_at`. No finding filed; recorded as closed.

### §3.5 OSS v1.1 delta (audit #5 §4) — re-verified by Track 3

- **#149 OSS5-A — PARTIAL (see §3.6).** **#158 OSS5-B — FIXED:** PDF blob 1,494,330 bytes at `docs/handbooks/oss_licensing_compliance_sbom_complete_masterbook_v1_1.pdf` (exact size); Pack 10 carve-out annotation verbatim at `docs/handbooks/README.md:41`. The v1 PDF is gone from the tree (swapped out, as planned). Exact PDF path for the #144 rebase follow-up: the path above.
- **C3 OVERTURNED — HOLDS (design):** `severity: "HIGH,CRITICAL"` kept in the PR-OSS5-A draft + `LICENSES.md` §6; the audit #4 PR-SEC4-F "drop the `severity:` line" instruction stays superseded. Both narrow residuals still open: GPL-3.0's default Trivy category (restricted/HIGH) is secondary-sourced only; whether `exit-code: 1` fires on a license-only SBOM scan is unverified (doubly moot — Trivy runs report-only by design, and no workflow exists to run it in).
- **D11 SHAs — UNVERIFIABLE IN REPO / STILL OPEN:** no landed workflow to check against; the resolved SHAs (checkout v4.2.2 `11bd7190…`, sbom-action v0.24.4 `dfcb83b9…`, trivy-action v0.36.0 `ed142fd0…`) stand as draft values only. D11-a/D11-b still open.

### §3.6 #149 OSS5-A — PARTIAL: the gate's files landed; the gate itself did not

PR #149 merged only the 4 non-workflow files: `.license-waivers.json` (+1), `LICENSES.md` (+12/−0), `test/python/test_check_license_waivers.py` (+246, 15 tests), `tools/check_license_waivers.py` (+333). **`.github/workflows/license-sbom-gate.yml` did not land.** The recursive tree at `94d604e` lists exactly two workflow files (`android-native.yml`, `dart.yml`) and no `*license*`/`*sbom*`/`*trivy*` workflow anywhere. This matches the plan's own caveat ("Glenn applies the workflow file — token-blocked from this VM"), and `LICENSES.md` §6 records it the same way. The resume report's "merged" therefore means the non-workflow files merged; **the CI gate does not exist and has never run** — no SBOM generated, no Trivy run, no SBOM artifact. Acceptance limbs (1), (2), (3)–(6) as live-CI behaviours and (7) (SBOM artifact) are unmet because there is no workflow to run them, not because the code is wrong. Limb (8) holds (Dart CI passed on the merge; the checker tests ran green via `python3 -m unittest discover`).

What did land, verified by full read (not just existence):
- **`.license-waivers.json`** — exactly 2 entries with license + justification + reviewer ("Glenn (GhostMan612)") + expiry ("2027-06-06"): `pkg:pub/ffmpeg_kit_extended_flutter@0.6.2` GPL-3.0 (own GPL-by-design build) and path entry `Id3Tagger.kt` LGPL-2.1-or-later (vendored jaudiotagger port). Top-level `policy` states the never-waivable set and that Mutagen is deliberately NOT pre-waived (D12-c). **Mutagen is absent — verified.**
- **`tools/check_license_waivers.py`** — stdlib-only, fail-closed by full 333-line read: gates every HIGH/CRITICAL + UNKNOWN/NOASSERTION finding; unwaived → exit 1; expired waiver → fail (even with no finding referencing it); never-waivable (AGPL-/SSPL-/CC-BY-NC/NOASSERTION) fails even if waived (checked before the waiver lookup); license mismatch → fail; PURL/version mismatch → fail (with `--sbom`, strict; without `--sbom`, weaker — fails only when the same package name appears under a different version; a waiver for a dependency Trivy did not report at all is a warning, not a failure — the docstring says so honestly); waived → pass with `::warning::`; bad input exits 2. 15 tests, all named for the acceptance limbs, green in CI on the merge.
- **`LICENSES.md` §6** — "SBOM License Gate & GPL Carve-Out Policy": GPL-* blocked unless waived (exact PURL/path + license + justification + reviewer + expiry); AGPL/SSPL/CC-BY-NC/NOASSERTION unconditional; Trivy is the detector (report-only JSON), the checker is the fail-closed point; Mutagen deliberately NOT pre-waived; workflow applied by Glenn; "The book's own text is not altered; this document is the authority for Tagger."
- **Nothing contradicts the carve-out:** root `LICENSE` still full GPL-3.0; `pubspec.lock` still `ffmpeg_kit_extended_flutter 0.6.2`; the `de0942a...94d604e` compare contains no `pubspec*`/Gradle/requirements change at all — **no new GPL dependency was introduced in the 20-merge window**, waived or otherwise.
- **N6 — PARTIAL** for the same reason: the "carve-out designed" half is closed; the "gate exists in CI" half is not. Closing it requires Glenn applying the workflow file (or an equivalent gate landing).
- **Follow-up (not a regression):** when the workflow is applied, the checker step should pass `--sbom sbom.cdx.json` — the plan's draft step omits it, leaving the weaker no-SBOM stale-waiver check.

### §3.7 #155 DOC5-A (widened S13) — FIXED

Zero present-tense claims that XOR `0x53` is the live backup encryption remain in live docs. `.opencode/agents/sovereign-library-widget.md:87,107` now SOV2 (legacy XOR noted as removed in PR-L); `.blueprints/CURRENT_STATE.md:205,216` fixed; `:133,139`, `.blueprints/ROADMAP.md:455,463`, `.blueprints/SESSION_HANDOFF.md:426,427,440` annotated "(removed in PR-L)" as history; `SECURITY.md:64-66` and `README.md:309` still correct. Every `0x53` hit repo-wide accounted for (9 files): the rejection-test fixture `test/backup_crypto_test.dart:23-24` (expected) + "removed in PR-L" annotations + two dated historical audit reports (`docs/remote-audit-2026-11-11.md:67`, `docs/adversarial-audit-2026-12-04.md:44` — frozen records of past state, not present-tense claims). `LEGACY_PHASE38_SECRET`: 5 files, all docs/audit reports in removal contexts; zero hits in `lib/` or `android/`. False positives dismissed: `tab_forge.dart` hits are `fixOriginal`; `StorageBridge.kt:1314` is `getColumnIndexOrThrow`.

---

## §4 — Audit #3 carried items (not re-counted in §1's audit #4/#5 rows)

- **Q2 — FIXED** (#151 W2-11, merged 18:08 UTC as `60f7e9d`, head `f71efe1`, CI 3/3 success): pure `buildWorkbenchFilterChain` at `lib/workbench/workbench_filter_chain.dart:119` (op-level `:12`, guard const `:9`, throws `:97`/`:177`); 18 pure tests in `test/workbench/workbench_filter_chain_test.dart` asserting the exact guard string (operative — they call the pure function, which did not exist pre-fix, so they cannot pass on pre-fix code); workbench calls the pure builder through thin adapters (`tab_workbench.dart:463/498`, call sites `:1229/:1336/:1413`); zero inline filter construction remains in the workbench; 4 SAVE PRESET widget tests via `find.byKey(ValueKey('workbench_save_preset'))`.
- **Q10 — FIXED** (#159 W2-16, merged 18:38 UTC as `b83d2f6`, head `132b4a1`, CI 3/3 success): 98 `find.byKey` lines added across 12 test files (counted from the diff); 25 `ValueKey` hooks across 8 production files; live check at `94d604e` shows 13 files with `find.byKey` (12 from #159 + `widget_goldens_test.dart` from #162); later PRs added keys, removed none.
- **C1–C4 — STILL OPEN** (workflow-gated, verified via the workflow files): C1 M7 (`dart.yml` still `pull_request: branches: [main]`, patch unapplied); C2 `dart.yml` still no `concurrency:`; C3 `dart.yml` still no `paths:`; C4 still tag pins (`checkout@v4`, `flutter-action@v2`) — SHA-vs-tag still Glenn's decision. C5–C9 were not re-verified on this track (outside the brief).

---

## §5 — Audit #6 (QA v1.2 delta) — 0 new findings; D15 built as decided

- **QA-D11 — CLOSED repo-side:** the book had no timestamp/suite name; v1.2 closed it book-side and #154's format now has `timestamp_utc` + `suite_name` (+ `test`). See §3.1 T4Q-M2.
- **D15 DECIDED (Glenn) — HOLDS, shape matches:** one JSON file per run at `docs/qa/runs/<date>_<sha>.json`, status `pass | fail | flaky | quarantined` — that is what landed, **not** the audit #6 amendment's `.jsonl` recommendation. The example file is explicitly a template.
- **C10 (book note, INFO-class):** v1.2's title metadata "Full QA-M14/QA-M15" overstates the patch (only M15 changed; M14 byte-identical) — recorded, not a repo finding.
- **QA-D12/D13/D14/D16:** D13 landed as qualify-with-footnote; D12 (device serials — `ZT4222BMWN` already in `COLD_START.md:28`, in the example file), D14 (rotation device scope), D16 (build order T4Q1→T4Q2→T4Q3, built in that order) remain open as decisions, recorded not decided.

---

## §6 — New regressions (4 MINOR, all introduced by the resume run itself)

No previously-holding audit #2/#3/#4/#5 fix was found broken. All four below are new defects introduced by merged PRs, found by reading every one of the 20 merged diffs (`gh api pulls/<n>/files`).

### T7-R1 — MINOR — #153: init guard set before the awaited init; a throw permanently disables the global audio listener

`lib/screens/main_shell.dart:231-234` (`AudioService.initializeGlobalListener`):
```dart
if (_globalListenerInitialized) return;
_globalListenerInitialized = true;
await PlaybackFx.init(player);
// … 8 .listen() calls + 3 addListener calls follow
```
The flag is set **before** `await PlaybackFx.init(player)` and before any listener attaches. If init throws, the flag stays `true`, no listener is ever attached, and every later call returns early as a no-op — the audio service is silently deaf (no error-stream handling, no queue reloads, no position persistence) for the rest of the process, with no retry path. Sole production call site is `_MainShellState.initState` (`:1173`), unawaited, so the throw surfaces only as an unhandled async error. No test covers the throw path (`test/audio_listener_init_test.dart` only tests the happy-path second call). Severity MINOR: the throw path is unproven in production (no known `PlaybackFx.init` failure on record), but the failure mode is silent and permanent for the process, and the fix is a two-line reorder (set the flag only after the subscriptions attach, or reset it in a `catch` and rethrow). Found independently by Tracks 1 (as T7-R1) and 4 (as T4-N3) — one defect, filed once here.

### T7-R2 — MINOR — #164: failed ReplayGain tag write now reports "TAGS WRITTEN ✓" (user-visible false success)

`MainActivity.kt` `runAsync` consolidation: `writeTags`/`readTags`/`startRecording`/`stopRecording` moved from per-call raw `Thread`s (which returned `result.error("TAG_ERROR", …)` on failure) into the shared `runAsync`, which returns `result.success(value)` for whatever the block returns — including `false`. `Id3Tagger.writeTags` returns `Boolean`, so a rejected write is now `success(false)`, not an error. The workbench ReplayGain path calls the channel directly and relies on throw-on-failure — `lib/tabs/tab_workbench.dart:253-258` ignores the return value, so `success(false)` falls through to "TAGS WRITTEN ✓" while no tags were written. The Forge path is **not** affected (`TagIO._writeOnce`, `lib/core/tag_io.dart:41-44`, checks `ok == true`); `pcm_recorder.dart` is also unaffected. Fix shape: make the ReplayGain call site check the return value (or route it through `TagIO.write`); alternatively have `runAsync`'s `writeTags` leg map `false` back to `result.error("TAG_ERROR", …)`. Device check: scan ReplayGain on a file whose tags cannot be written and confirm the report says "Tag Write Failed".

### T7-R3 — MINOR — #151: `_loadPeaks` swallows all peak-extraction errors silently

`lib/widgets/waveform_studio.dart` (`_loadPeaks`):
```dart
List<double>? data;
try {
  data = await _extractPeaks(widget.filePath);
} catch (_) {
  return;
}
```
A missing file, ffprobe failure, or any other extraction error now leaves the waveform silently empty with no log line. The previous behavior (unhandled async error) was worse for stability, so this is fail-soft — but it is a new silent-failure shape with zero diagnosability, the same shape audit #4 filed as S14 for the boot sweep. Fix shape: one line — a `debugPrint` (or a status message) in the `catch` before returning.

### T7-R4 — MINOR — #149: license checker does not enforce justification/reviewer on waiver entries (dormant)

`tools/check_license_waivers.py` (`load_waivers`): the D12 design requires waiver entries to carry exact PURL/path + license + justification + reviewer + expiry. The checker enforces exactly-one-of purl/path, license presence, and ISO-8601 expiry — but `justification` and `reviewer` are read with `.get(...) or ""` and never validated, so a waiver entry with both empty passes. The shipped `.license-waivers.json` has both fields populated, so nothing is wrong today — and the gate has **no live effect** until Glenn applies the workflow file (§3.6), so this is dormant-only. Fix shape: require non-empty `justification` and `reviewer` in `load_waivers` (exit 2, like the other shape errors).

### Per-PR regression verdicts (all 20 diffs read)

| PR | Subject | Verdict |
|---|---|---|
| #116 | Git/CI-CD handbook (docs-only) | No regression. Docs-only; no code touched. |
| #148 | S12 WebView session end + N3 tapjacking | No regression. `dispose()` clears cache + cookies; `onPageStarted`/`onPageFinished` re-validate and null the controller; `build()` replaces the widget with PAGE UNAVAILABLE error UI when `_error != null`, so the off-allowlist page is never rendered. Manifest: inert flag removed, one permission added; S2 holds by inspection. |
| #149 | OSS5-A license gate (non-workflow files) | **T7-R4** (above). Otherwise no regression: waivers match D12 exactly; `LICENSES.md` §6 states the policy verbatim. Workflow file did not land (Glenn-applies) — gate dormant. |
| #150 | T2A staged restore + rollback | No regression. Fail-closed ordering (version → validation → manifest → free-space → snapshot → journal → apply → rollback). Secrets-only-if-present invariant preserved in moved `_applyBackupPrefs` (`vault_rollback.dart:500-508`). Observation (not filed, D-T2-5 covers it): `recoverRetainedJournal` has no caller — retained journal is manual-only, no boot-time auto-recovery. |
| #151 | W2-11 filter-chain extraction | **FIXED (Q2, §4)**; new finding **T7-R3** (above). Op→filter mapping moved verbatim; no media-behavior change. |
| #152 | T4Q1 rotation/rebuild tests (test-only) | No regression. Test-only addition; no production code touched. |
| #153 | T4Q2 idempotent listener init | **T7-R1** (above). Otherwise no regression: guard is a no-op second call; `dispose()` stores + cancels the 5 subscriptions; M1 assignment line untouched. |
| #154 | T4Q3 device-result log (docs-only) | No regression. D15 shape confirmed (§5). README §8 qualified (QA-D13 option (a)). |
| #155 | DOC5-A S13 XOR-doc correction | No regression. All present-tense XOR-as-live claims reworded; no live-code change. |
| #156 | S14 boot-sweep failure surfacing | No regression. `migrateLegacyTokens` return-type change contained: only callers are `main.dart:34` (updated) and the migration tests; failures persist under `secret_store_boot_sweep_failed_keys`; Doctor injects the hit from persistent state. |
| #157 | T2B manifest + schema versioning | No regression. Manifest build/verify, digest-before-write refusal, legacy-with-warning, v1 warning, playlist `schemaVersion: 1` + future-version refusal — all as planned. |
| #158 | OSS5-B handbook v1.1 placement (docs-only) | No regression. Annotation verbatim at `docs/handbooks/README.md:41`; GPL posture consistent with `LICENSES.md` §6 and the waivers file. |
| #159 | W2-16 find.byKey migration | **FIXED (Q10, §4)**; no regression. All changes additive (hooks + finder migration); no production logic touched. |
| #160 | T2C KDF 600k + timestamped exports + free-space preflight | No regression. KDF 250k→600k, decrypt honors stored count; `exportConfig` returns the timestamped filename, Dart handles the `String?` return; free-space preflight 2× backup / 2.2× restore. Observations (not filed): `autoImportConfig` now picks the newest `sovereign_config%.bin` by `DATE_MODIFIED DESC` (same auto-import semantics, slightly wider surface; audit #5's stale-file-live-state note still applies); narrow native `apply()` + Dart `reload()` race on EQ save can leave the Dart prefs cache stale until the next reload (UI unaffected — `eqGains.value` is set from the snapshot). |
| #161 | T2D golden fixtures + restore tests | No regression. Fixtures synthetic only, deterministic salt/IV, generator round-trips the encryption before writing. `isSupportedBackupVersion` gates `_restoreAll` entry as well as inside `runStagedBackupRestore` (defense in depth). |
| #162 | T4A frame telemetry + golden tests | No regression. `PcmWavePainter` moved verbatim (paint logic identical, `super(repaint: bars)`, `shouldRepaint → false` preserved). `FrameTelemetry` is aggregate counters only — no per-frame list, no unbounded growth. M1 assignment untouched. Observation (not filed): Photos `dispose()` hardcodes telemetry surface `'library'` — a transient mislabel only. |
| #163 | T4B RepaintBoundary + frame-baseline reset | No regression. `PcmWaveView` wraps the `CustomPaint` in a `RepaintBoundary`; workbench call site is a 2-line swap. RESET FRAME BASELINE button additive. |
| #164 | T4C perf hygiene | **T7-R2** (above — the one user-visible regression). Otherwise no regression: EQ native batch preserves the Dart fallback + restore logic (test assertion change tracks the real error text, not a weakening); raw `Thread` → cached daemon pool with `shutdown()` in `onDestroy`; `MemoryPressure.releaseCaches` additive; `pumpAndSettle` gained 10 s timeouts. |
| #165 | T5A limit clamp 1–50 | No regression. Clamp applied at `search_media` entry; M4 cancel path (`active_jobs`, `_run_cancellable`) untouched. |
| #166 | T6A Ghost golden eval + stable error shape | No regression. `ghost_brain.dart` changes purely additive `errorCode`/`errorId` on 13 existing error replies (routing regexes/branches untouched); RRF region untouched. |

### Holds spot-checked as untouched by the diffs (holds by inspection — no full re-read claimed where none was done)

- **M4 (bridge cancel):** only #165 touches `bridge.py`, and its sole production hunk is the clamp at the `search_media` entry; `active_jobs` / `_run_cancellable` / `get_formats` cancel paths untouched.
- **S2/S3/S4/S5/S7/S8/S10/S11:** no diff touches `network_security_config.xml`, `secure_redirect.dart`, `embedding_model.dart`, `whisper_model.dart`, `whistle_model.dart`, `dart_spider.dart`, `cloud_pcloud.dart`, `proguard-rules.pro`, or the `clearPassword` region of `StorageBridge.kt` (#160's StorageBridge hunks are `exportConfig`/`getFreeSpaceBytes`/`autoImportConfig`/self-test only). #148's manifest change is the inert-flag removal + one permission.
- **F1–FF10 (media):** no diff touches `video_dsp_builders.dart`, `ffmpeg_executor.dart`, `media_forensics.dart`, `media_probe.dart`, `speech_to_text.dart`, or `tab_pipeline.dart`. #151's chain refactor preserves the op→filter mapping verbatim; the T3-M1 faststart gap, T3-M3 Range/resume gap, T3-M4/T6-m3 watchdog gap, and T3-MAJ1 ThumbnailRepository gap remain exactly as filed (Stream B blocked — not re-filed here).
- **B1 (narrowed):** `whisper_model.dart` / `speech_fallback.dart` untouched by all 20 diffs; Settings download + on-demand fetch still landed; model still unbundled (141 MB) and no `job_id` shape — T6-M3 carried, Stream B blocked.
- **Q1/Q3/Q4/Q5/Q7/Q9 closures:** test files touched only by finder migration (#159) and the EQ-batch mock update (#164, assertion text tracks the real error string); no closure re-opened.
- **PR-A–N-small:** `vault_backup.dart` / `settings_screen.dart` changes preserve the four-store backup shape; `ghost_brain.dart` RRF region untouched; `flushNow` / lifecycle persist paths in `main_shell.dart` untouched (only additive telemetry/listener lines).
- **Workbench queue:** `workbench_queue.dart` untouched by all 20 diffs.

---

## §7 — Closed items spot-check (confirm they stayed closed; not re-opened as findings)

| Item | Verdict | Evidence at 94d604e |
|---|---|---|
| SEC1/SEC2 CLOSED | **Holds** | Zero live-code hits for `0x53`, `LEGACY_PHASE38_SECRET`, or any XOR fallback in `lib/` + `android/`. `0x53` → 9 hits, all docs + the rejection-test fixture `test/backup_crypto_test.dart:23-24` (`bytes.map((b) => b ^ 0x53)`). `LEGACY_PHASE38_SECRET` → 5 hits, all docs. The one `XOR` code-search hit on `lib/tabs/tab_forge.dart` is a substring false positive on `fixOriginal` (verified two ways). Boot sweep present (`lib/main.dart:32`). |
| C3 OVERTURNED | **Holds** | `severity: "HIGH,CRITICAL"` is in the PR-body draft + `LICENSES.md` §6 prose; no `license-sbom-gate.yml` landed, so there is no landed line to confirm — the line is unlanded, not violated. Gate verdict is Track 3's (§3.6). |
| D15 DECIDED | **Holds** | `docs/qa/runs/2026-12-06_example.json` matches the decided shape (one JSON per run, v1.2 M15 fields verbatim, `pass \| fail \| flaky \| quarantined`); README §8 qualified with a provenance footnote. |
| M1 HOLDS | **Holds** | Single assignment now at `lib/screens/main_shell.dart:1175` (was :1162 at `de0942a`; +13 lines from the #153/#162/#164 edits); `grep -c` for the assignment = 1; extracted fn `heavyOperationActive()` at `:75`; read at `ghost_world.dart:715` untouched. Audit #4's coordinator correction stands. |
| B2 HOLDS in the form landed | **Holds** | All 8 orientations mapped in `ExifOrientation.kt:14-20` (7 named transforms + `else -> null` for NORMAL/UNDEFINED). Still legacy `android.media.ExifInterface` (import at :8) — D2 AndroidX migration still open (T3A not built, Stream B blocked); T3-MAJ1 precision gap is §2.1, not re-filed here. |
| Merge ledger | **Holds, no discrepancy** | All 20 PRs show `state: closed`, `merged: true` via `gh api` — #116 (head `6d37b1d`, merged 2026-12-06T14:50:25Z) and #148–#166 (merged 16:45–21:30 UTC 6 Dec 2026). Main is `94d604e`. Every head's check-runs are all `success` (docs PRs 1 run, code PRs 3 runs). Open PRs: 17 total = #147 (draft, docs-only) + 16 handbook drafts (#117, #132–#146). **Zero open code PRs.** |

---

## §8 — Corrections to prior records (verified on main 94d604e)

1. **#149 OSS5-A is PARTIAL, not FIXED.** The resume report's "merged" means the 4 non-workflow files merged; the license-gate workflow file never landed and the gate has never run (§3.6). This is the single most consequential correction in this audit.
2. **Stream B's "ExifOrientation.kt does NOT exist" is wrong on main.** It exists at `94d604e` with the legacy `android.media.ExifInterface` import — a stale-`fix/audit2-m4-base`-checkout artifact. The plan body's "legacy ExifInterface in exactly two files" premise holds on main.
3. **Stream B's "loadPhotoThumbnail applies NO rotation on either leg" is wrong on main.** At `94d604e` the fallback leg rotates (`StorageBridge.kt:363`). The audit #4 plan-body premise holds on main.
4. **S13r was fixed by DOC5-A #155, not by SEC4-A #148.** SEC4-A's file list contains no doc file; #155 fixed all the S13 lines. No double-fix, no conflict.
5. **T6-m1 precision:** the photo export paths already check the publish `update()` and delete on failure (pre-audit-#4 hardening); the finding's named functions (`exportTextToDownloads`, `exportConfig`) and legacy branches are the still-open part.
6. **T4C's `--no-fatal-infos`: CLOSED BY DECISION** (KEEP recorded in PR #164 body), not an open minor. The `whisper_download_test.dart:11` `deprecated_member_use` footnote could NOT be confirmed — line 11 is the crypto import.
7. **Animated-blur premise was wrong:** no `BackdropFilter` / `ImageFilter.blur` anywhere in `lib/`; the cost is the CyberBackdrop shader. Recorded as PARTIAL (harness exists, Moto G numbers owed), not as a fixed-by-deletion.
8. **T2-M1 built shape:** validates-then-applies-in-place with rollback, not literal staging-copies-plus-swap — recorded as the built shape, not a missing limb.
9. **T7-R1 / T4-N3 are one defect** (flag-before-init), found independently by Tracks 1 and 4 — filed once here as T7-R1.
10. **Follow-up observations (not regressions, not findings):** (a) when the gate workflow is applied, pass `--sbom sbom.cdx.json` to the checker for the strict stale-waiver check; (b) `docs/handbooks/README.md` now carries stale C3 wording ("C3 STILL WRONG", "license findings carry no severity") contradicting the audit #5 overturn, two lines from the new annotation — worth a one-line correction in the doc-stream follow-up; (c) #156's S14 fix injects via `DoctorPatchId` in `_runDoctor`, not the `DoctorState` sealed variant the plan named — same outcome, recorded so a future audit does not expect the variant.

---

## §9 — What would change the verdict + still-open list + device legs

### Still open (consolidated)

- **Majors (3):** T3-MAJ1, T6-M2, T6-M3 — all Stream B (T3A/T3D/T3B/T3C/T6B), 0 PRs built. Unblocks: Glenn's explicit go-ahead on the flagged `git fetch`/merge action itself, or Glenn-side / local-model execution of the git work.
- **Major partial (1):** T2-M1 limb 3 — boot hook for `recoverRetainedJournal()` + secret handling (D-T2-5 leg).
- **Minors still open (audit #4, 18):** S6py, N1, N2, N4, N5, T4-16KB, T3-M1, T3-M2, T3-M3, T3-M4, T3-M5, T3-M6, T3-M7, T3-M8, T3-M9, T6-m1, T6-m3, T4-JSON. **Minors partial (2):** animated blur (Moto G numbers), N6 (gate workflow).
- **Minors still open / partial (audit #5):** T2-m6 (D-T2-1), T2-m2 bundling (D-T2-3), T2-m5 widget shell, T4Q-m3 `detached` branch; T2-i1 INFO still true (D-T2-2).
- **Audit #3 carried:** C1–C4 (workflow-gated, Glenn applies).
- **New regressions (4 MINOR):** T7-R1, T7-R2, T7-R3, T7-R4 (§6) — small follow-up PRs; T7-R2 is the only user-visible one.
- **Decisions still open (recorded, never decided):** D1/D2/D3/D4/D5/D7/D9/D10, PR-N, N1, N2, C4, C9, C13, signing route, versionCode scheme, D-T2-1–D-T2-6, D11-a/b, D12-a/b/c/d, D3, D10, QA-D12/D13/D14/D16, S9/S15. None re-litigated here.
- **Out of this audit's scope (still pending):** the 16 handbook PRs (#117, #132–#146, all CONFLICTING/DIRTY on the README add/add) + #147 (draft, correction + refresh pending, snapshot now 19+ merges stale); REPO_STATE refresh deferred until the doc merges resume.

### Device / Glenn-side legs still owed (acceptance gates, not code findings)

- **Backup wave:** T2A crash/corrupt restore on Moto G (prior state intact); T2B 1-byte-flip round-trip (clean refusal, live data untouched); T2C nearly-full-disk refusal (clean refusal, no partial file); T2D in-app restore of the golden `.sov2` (copy fixture to Downloads, restore with `golden-test-passphrase`, expect the `New List` / `new-host` state).
- **QA:** T4Q1 rotation acceptance on all four surfaces + kill-from-recents restore; T4Q3 first measured run on the Moto G (the log's first real row); T4B blur/backdrop ON-vs-OFF before/after numbers via the Doctor baseline + RESET procedure.
- **Security/perf:** WebView session/302/overlay checks (Genius page close/reopen, 302-to-off-allowlist block, overlay tap-through on the backup-passphrase screen); S14 forced migration failure appears in Doctor; frame profile on the wave view; host gate + Moto G smoke for the merged wave (#148–#166), #100's Flat Curve guard especially.
- **Regression device check:** T7-R2 — scan ReplayGain on a file whose tags cannot be written; confirm the report says "Tag Write Failed".

---

## §10 — Method, limits, and process notes

- **Method:** four parallel read-only tracks in `gh api`-only mode (blob/tree/PR reads, code search, check-runs) against main `94d604e`; each track verified its findings hunk-by-hunk against the merged PRs' acceptance criteria and the baseline reports. Track 4 read all 20 merged diffs in full for the regression hunt. No branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees anywhere in this audit. No execution-risk flag tripped on any track. `spider.py`/`updater.py` never opened (PR-M block). The 16 open handbook PRs and #147 were not re-audited (docs-only, out of scope).
- **Verification limits (stated, never claimed):** no checkout at `94d604e` exists on this VM (the stream-d worktree was removed in the resume-run cleanup), so the Dart suite, `flutter analyze`, and all on-device behavior are unverifiable locally. The Python suite was not re-run (audit #5's 116-test pass on `de0942a` stands as the last run). CI is the adjudicator; local test counts quoted in this report are as reported in the merged PR bodies, not re-run here. Flutter 3.47.7 exists on this VM (`~/workspace/flutter-sdk/flutter/bin/flutter`) but was not used — there is no checkout to run it against, and creating one was outside this audit's read-only brief.
- **Premise corrections carried into this audit:** the audits' "no Flutter/Dart toolchain on this VM" premise was wrong (Flutter 3.47.7 exists); the resume run's Stream D used it. This audit's "no checkout" limit is a different, current fact — do not conflate the two.
- **No flags tripped:** none on any of the four tracks or in synthesis. Track 4's two failed execs were its own shell quoting errors (jq/`-r` misuse), recovered by re-running corrected — not flags. Track 1's and Track 2's recorded failed execs were the same class (non-zero exits on API reads), not flags.
- **Sources:** audit #4 report (`~/workspace/your_files/sovereign-tagger-adversarial-audit-4-2026-12-05.md`), audit #5 report (`~/workspace/your_files/sovereign-tagger-adversarial-audit-5-2026-12-05.md`), audit #6 report (`~/workspace/your_files/sovereign-tagger-adversarial-audit-6-qa-v12-delta-2026-12-06.md`), Stream B blocked file (`~/workspace/tagger-prs/audit4/stream-b-blocked-2026-12-06.md`), PR plan bodies (`~/workspace/tagger-prs/audit4/pr-bodies/`, `~/workspace/tagger-prs/audit5/pr-bodies/`, `~/workspace/tagger-prs/audit6/pr-bodies/`), live `gh api` evidence at `94d604e`, and the four track reports listed in the header.

*Report saved: `~/workspace/your_files/sovereign-tagger-adversarial-audit-7-reverification-2026-12-06.md`. Track reports: `~/workspace/tagger-prs/audit7/track-reports/track1-backup.md`, `track2-audit4.md`, `track3-security-oss.md`, `track4-crosscutting.md`.*
