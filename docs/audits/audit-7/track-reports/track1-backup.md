# Sovereign Tagger — Audit #7, Track 1: Backup lens re-verification

**Repo:** GhostMan612/sovereign_tagger · **Head:** `94d604e` (`test(audit4): Ghost golden tool-selection eval + stable error shape (T6-M1/T6-m2) (#166)`, 6 Dec 2026 21:30 UTC)
**Date:** 6 Dec 2026 · **Mode:** READ-ONLY re-verification. No branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees created. `spider.py`/`updater.py` never opened. No decisions taken; all open D-items recorded as still open.
**Baseline:** audits #4 and #5 (both against `de0942a`, both NOT RECONCILED) + audit #6 QA v1.2 delta. Merged since baseline: #116 + #148–#166 (20 merges). In this track's scope: #150 (T2A), #152 (T4Q1), #153 (T4Q2), #154 (T4Q3), #157 (T2B), #160 (T2C), #161 (T2D). Zero open code PRs at verification time (open PRs are handbook/docs only: #117, #132–#147).

## Verdict: 11 FIXED, 3 PARTIAL, 2 STILL OPEN (decision-gated), 1 INFO still true, 1 new MINOR regression

| Finding | Verdict | Supposed fix |
|---|---|---|
| T2-M1 staged restore + rollback | **PARTIAL** | #150 T2A |
| T2-M2 manifest + per-store SHA-256 | **FIXED** | #157 T2B |
| T2-M3 v1 silent skip + playlist version | **FIXED** | #157 T2B |
| T2-m1 PBKDF2 250k | **FIXED** (600k) | #160 T2C |
| T2-m3 fixed filename overwrite | **FIXED** | #160 T2C |
| T2-m4 free-space preflight | **FIXED** (2× / 2.2×) | #160 T2C |
| T2-m2 media not backed up | **Labelling FIXED; bundling STILL OPEN** (D-T2-3) | #160 T2C (label only) |
| T2-m5 golden fixtures + restore tests | **PARTIAL** | #161 T2D |
| T2-m6 D2D split-brain | **STILL OPEN** (D-T2-1) | — (decision) |
| T2-i1 Argon2id absent | **Still true** (D-T2-2 open) | — |
| T4Q-M1 rotation/rebuild-survival tests | **FIXED** (host tests; device leg still owed) | #152 T4Q1 |
| T4Q-m1 unguarded `initializeGlobalListener` | **FIXED** | #153 T4Q2 |
| T4Q-m2 handler no dispose | **FIXED** | #153 T4Q2 |
| T4Q-m3 process-death restore test | **PARTIAL** | #152 T4Q1 item 5 |
| T4Q-M2 device result log + README table | **FIXED** (repo side; first measured run still owed) | #154 T4Q3 |
| C2 (allowBackup/rules) | **HOLDS** (still overturned) | — |
| C4 gap (2) (stores versioned) | **HOLDS, now fully closed** (4/4 stores + envelope) | #157 T2B |
| **T7-R1 (NEW, MINOR)** init guard set before async init | **OPEN** (regression from #153) | — |

No execution-risk flag tripped on any read in this track. All verification via `gh api` blob/tree/PR reads (primary) against `94d604e`. The local clone at `~/workspace/tagger-prs/sentinel-slice3/repo` was not switched; its `main` ref was not needed — every line cited below was read from the `94d604e` blob via `gh api` (working copies kept at `~/workspace/tagger-prs/audit7/work/` for citation only, not a checkout).

**Not verified from this VM (stated, never claimed):** the Dart/Flutter test suite was not run here (no worktree at `94d604e`, no Flutter toolchain on this VM) and `flutter analyze` was not run. CI is the adjudicator. Check-runs on the seven in-scope merge commits, read via `gh api` 6 Dec 2026: `build=success` on all seven (93a3cce, c2e61fa, 6e5733e, c9e3075, b391974, 4a28011, 3dd6a77); the `Android debug android-arm64/x64` checks read `success` on #152/#157/#160/#161 and `cancelled` on #150/#153/#154 (cancelled, not failed — consistent with superseded runs; not re-litigated here). All seven PRs are `state=closed`, `merged_at` 6 Dec 2026 17:30–19:08 UTC. Python suite not re-run (no code touched in this track; audit #5's 116-test pass stands as the last run on `de0942a`).

---

## T2-M1 — PARTIAL — Staged restore with rollback (#150)

Acceptance limbs from audit #5 §7 PR-T2A: (1) snapshot before any write; (2) simulated failure after settings write restores pre-restore state (test-asserted); (3) mid-restore process death leaves old or new state, never a mix; (4) rollback dir deleted on success, retained + UI notice on failure.

**Limbs (1), (2), (4) FIXED — verified in code:**

- `lib/core/vault_rollback.dart:579` `runStagedBackupRestore()` orders the work: version gate (`:590`) → `validateRestorePayload` (`:600`-ish) → manifest verification → free-space preflight (`:641`) → `captureRollbackSnapshot` (`:671`) → `writeRollbackJournal` (`:688`) → apply. Nothing is written before the snapshot + journal.
- Snapshot covers all four vault stores (via the `VaultBackupStores` seam), the 23 `restorePrefsKeys`, and the four secret keys (`captureRollbackSnapshot`, `:117`). Rollback restores stores (or clears to absent via the new `clear*` callbacks), prefs, and secrets (`restoreRollbackSnapshot`, `:200`-ish). `lib/core/vault_backup.dart` `VaultBackupStores` gains the `clear*` callbacks with real defaults; `GhostVectorIndex.clearIndex()` exists (`lib/services/ghost_vector_index.dart:158`).
- On any apply failure the in-memory snapshot is restored and the journal retained with its path returned (`vault_rollback.dart:700`-ish; `StagedRestoreResult.journalRetained` / `journalPath`). `lib/screens/settings_screen.dart:767` surfaces it: `"ERR: Restore failed — Prior state restored.\nFailed: …\nPrior-state journal retained at ${result.journalPath}"`. On success the journal is deleted (`:739` `deleteRollbackJournal`); `journalRetained` is set only if the delete itself throws, and the UI then notes `"Rollback journal could not be removed: …"` (`settings_screen.dart:756-758`).
- Tests in `test/settings_restore_test.dart` group `T2A staged restore with rollback` (`:283`): full success deletes the journal (`:284`); store failure after the settings write rolls everything back (`:329`); corrupt payload refuses before any write (`:369`); snapshot failure aborts before any write (`:392`); v1 applies settings only (`:417`); absent vector index / memory roll back to absent (`:437`); retained journal recovers pre-restore state (`:490`).

**Limb (3) PARTIAL — the missing piece, exactly as PR-T2A's own body disclosed:**

- No boot hook wires up recovery. `recoverRetainedJournal()` exists (`vault_rollback.dart:415`) but has **zero production call sites** — its only caller is the test at `test/settings_restore_test.dart:509`. A mid-restore process death still needs a manual recovery path; nothing runs it at boot.
- The journal deliberately omits secrets (`readRollbackJournal` returns `secretValues: <String, String>{}`; the PR body states secrets are never written to a plaintext file). Consequence: a process death after a secret write (`genius_key` / `acr_key` / `acr_secret` / `hf_token`) cannot be recovered from the retained journal — the journal restores stores + prefs only. In-process rollback is full (in-memory snapshot carries secrets); journal-based recovery is not.
- Design note (not a gap against the plan as built): the implementation validates-then-applies-in-place with rollback, not literal staging-copies-plus-swap. The pre-write validation (`validateRestorePayload` + manifest verification) is the verify step; the plan's acceptance does not require literal staging copies, so this is recorded as the built shape, not a missing limb.

**Verdict: PARTIAL.** In-process staged restore + rollback is complete and test-asserted; process-death atomicity remains code-inspection + Moto G device test, pending the D-T2-5 boot-hook leg (decision still open).

---

## T2-M2 — FIXED — Manifest + per-store SHA-256 (#157)

- `lib/core/vault_backup.dart:140` `vaultBackupManifestFormatVersion = 1`; `:157` `buildVaultBackupManifest()` emits `format_version`, `app_version`, `created_at`, and per-store `bytes` + `sha256` (SHA-256 over the UTF-8 payload bytes, `package:crypto`); `:187` `verifyVaultBackupManifest()` recomputes digests and reports per-store errors (`:229` `'${label} digest mismatch'`), including a "store not in the manifest" error for present-but-unlisted stores.
- `_backupAll` stamps it (`lib/screens/settings_screen.dart:656-660`): `backup['manifest'] = buildVaultBackupManifest(backup, appVersion: provenance?.versionName ?? 'unknown', createdAt: backup['timestamp'] as String?)`.
- Restore verifies digests after decrypt and before any write: `runStagedBackupRestore` runs manifest verification right after payload validation and before the free-space check, snapshot, journal, and apply (`vault_rollback.dart:600`-ish). On mismatch it returns `failed: ['Sentinel index digest mismatch']` (etc.) with `rolledBack: false`, no journal, nothing written — test-asserted (`test/settings_restore_test.dart:555`).
- Legacy backups (no manifest) still restore: `verifyVaultBackupManifest` returns `isLegacy: true` with no errors, and the restore adds the warning `'Legacy backup — no integrity manifest; digests not verified.'` (`vault_rollback.dart:630`), surfaced in the UI status line (`settings_screen.dart:759-761`). Test-asserted (`settings_restore_test.dart:583`).

All five PR-T2B acceptance limbs for this finding hold.

## T2-M3 — FIXED — v1 silent skip + playlist schema version (#157)

- v1 warning: `vault_rollback.dart:635` adds `'Vault stores not included in this backup (v1); settings, EQ, and queue restored only.'` to `StagedRestoreResult.warnings` when `backupVersion == 1`; the UI appends warnings to the success status (`settings_screen.dart:759-761`). Test-asserted (`settings_restore_test.dart:606`: v1 restores `['Settings', 'EQ', 'Queue']` with the warning; `:417` v1 applies settings only and skips vault stores). The silent-success shape from audit #5 (`settings_screen.dart:765-767` on `de0942a`) is gone.
- Playlists: `lib/core/playlists.dart:131` `static const int schemaVersion = 1`; `:135` `exportLibraryJson()` stamps `'schemaVersion': schemaVersion`; `:147-152` `importLibraryJson()` refuses future versions (`'Unsupported playlist library schema'`) and non-integer versions. `validateRestorePayload` enforces the same pre-write (`vault_rollback.dart`, library branch). Test-asserted (`settings_restore_test.dart:631`, `:667` — library `schemaVersion: 2` in the payload is refused before any write).
- **Known mid-build find confirmed in place:** `runStagedBackupRestore` now refuses unknown versions up front — `isSupportedBackupVersion` (`vault_rollback.dart:64-65`: `version == 1 || version == 2`), returning `'Unsupported backup version: $backupVersion.'` before any write (`:590-593`). `_restoreAll` uses the same helper instead of its inline check (`settings_screen.dart:738`). Test-asserted including the gate unit checks (`settings_restore_test.dart:867`, `:906`: accepts 1 and 2 and nothing else — 0, 3, 999, `'2'`, `null` all refused).

## T2-m1 — FIXED — PBKDF2 250k → 600k (#160)

- `android/app/src/main/kotlin/com/sovereigntagger/StorageBridge.kt:54`: `private const val DEFAULT_PBKDF2_ITERATIONS = 600000`. New backups encrypt at 600k (`:1063`, `:1074` emits `SOV2:P:600000:…`); native self-test format assertion updated to `SOV2:P:600000:` (`:1168`).
- Old backups still decrypt at their stored count: the decrypt path honours the `SOV2:P:<iterations>:` field, bounded 1,000–2,000,000 (`:1112` `MIN_PBKDF2_ITERATIONS = 1000`, `MAX_PBKDF2_ITERATIONS = 2000000`, `:56-57`), with the legacy 10,000-iteration path retained (`:55`, `:1119`). The existing `SOV2:P:250000:` mock-payload test is untouched as the backward-compat fixture (`test/backup_crypto_test.dart:143`).
- Glenn-decided count recorded, not judged: **600,000** (OWASP floor, per PR-T2C body; D-T2-2's Argon2id half remains open — see T2-i1).

## T2-m3 — FIXED — Timestamped export filenames, never overwrite (#160)

- `StorageBridge.kt:1244-1253` `uniqueBackupFileName()`: `sovereign_config-yyyyMMdd-HHmmss.bin` with a `-2`/`-3`/… suffix while the name exists. `exportConfig()` (`:1258`) writes that name and returns it (`String?`); the UI reports the actual file (`settings_screen.dart`: `"written to Downloads/$fileName"`).
- `autoImportConfig()` (`:1300-1325`) now picks the **newest** `sovereign_config*.bin` in Downloads (MediaStore `DATE_MODIFIED DESC` on Q+, newest `lastModified()` pre-Q), so legacy fixed-name files are still found by recency.

## T2-m4 — FIXED — Free-space preflight on backup and restore (#160)

- New channel method `getFreeSpaceBytes` (`StorageBridge.kt:1291-1297`: `StatFs(dir.absolutePath).availableBytes`; `'external'` → external storage, otherwise the given path), wired in `MainActivity.kt` and `StorageClient.getFreeSpaceBytes()` (`lib/core/storage_client.dart:259-260`).
- Backup (`_backupAll`, and the config export `_exportConfig` too): after encryption, requires free space on the external volume ≥ **2×** the encrypted payload bytes (`backupFreeSpaceRequiredBytes`, `vault_rollback.dart:67`); refuses with `ERR: Not enough free space for backup: need <n> bytes, have <m>.` before calling `exportConfig`. A failed free-space query also refuses, fail-closed (`settings_screen.dart:675-678` backup path; `:362-380` config-export path with a snackbar).
- Restore (`runStagedBackupRestore`): after payload validation and manifest verification, **before the snapshot and before any write**, requires free space in the docs dir ≥ **2.2×** the decrypted payload bytes (`restoreFreeSpaceRequiredBytes`, `vault_rollback.dart:69-70`: `(payloadBytes * 11 + 4) ~/ 5`); refuses with `'Insufficient free space for restore staging: need $requiredBytes bytes, have ${availableBytes ?? 0}.'` and writes nothing — no journal, no prefs, no stores. Query failure refuses the same way (`'Free-space check failed: …'`).
- Thresholds recorded (Glenn's call D-T2-4 as built): **backup 2×, restore staging 2.2×**. Tests (`test/settings_restore_test.dart:701-777`): thresholds 2×/2.2× with rounding (`restoreFreeSpaceRequiredBytes(101) == 223`); insufficient-staging refusal with nothing written and no journal; query-failure refusal; exact-threshold boundary proceeds.
- Device leg still owed (Glenn-side, Moto G): backup with a nearly-full disk → clean refusal, no partial file. Not claimed from this VM.

## T2-m2 — Labelling FIXED; media bundling STILL OPEN (D-T2-3, Glenn's call)

- The Backup & Restore section now states it (`lib/screens/settings_screen.dart:2587`): `"INDEXES ONLY — SETTINGS, EQ, QUEUE AND VAULT INDEXES. MEDIA FILES ARE NOT INCLUDED."` The payload is unchanged (4 stores + settings/EQ/queue; queue holds paths, not bytes) — media files, thumbnails, artwork, and lyrics sidecars are still not backed up, and restores still do not report dangling paths. Media bundling itself was not built and is not decided here; D-T2-3 remains open.

## T2-m5 — PARTIAL — Golden archive fixtures + restore-path tests (#161)

**Present and verified:**

- Committed fixtures under `test/fixtures/`, all under the 50 KB cap (sizes read from the `94d604e` tree): `golden_backup_v1.json` **492 B** (decrypted v1 envelope: settings/EQ/queue only, no vault stores, no manifest), `golden_backup_v2.json` **4,233 B** (decrypted v2 envelope: all four stores + manifest `format_version: 1`, `app_version: 1.0.0-golden`), `golden_backup_v2.sov2` **5,724 B** (real encrypted archive, `SOV2:P:600000:`), plus `generate_golden_fixtures.js` (6,929 B, Node stdlib only, deterministic salt/IV, round-trip verified). Synthetic data only (`SAMPLE ANCESTOR A`), throwaway passphrase `golden-test-passphrase` — D-T2-6 honored as built. Fixture manifest verified by independent read: all four stores present with `bytes` + `sha256` (`sentinel_store` 903 B, `ghost_vectors_b64` 1,456 B, `ghost_memory` 222 B, `library` 170 B).
- Tests: `test/vault_backup_test.dart` T2D group (`:297`): fixtures under the 50 KB cap (`:304`); v1 is a legacy envelope with no stores (`:315`); v2 manifest verifies against recomputed digests (`:331`); v2 store payloads parse as valid exports (`:352`); encrypted fixture pins the `SOV2:P:600000:` format (`:385`). `test/settings_restore_test.dart` T2D group (`:779`): golden v1 restores settings/EQ/queue only with the v1 skip-warning and stores untouched (`:799`); golden v2 restores everything (`:828`); v1-then-v2 upgrades to the v2 state (`:853`); future envelope version 999 refuses with nothing written and no journal (`:867`); one flipped byte in the golden v2 sentinel store refuses on digest mismatch with nothing written (`:889`); version-gate unit checks (`:906`).
- Wrong-passphrase: covered by the existing test `test/backup_crypto_test.dart:82` (`'decryptConfig bubbles authentication failure and refuses silent XOR fallback'` — native `AEADBadTagException: Tag mismatch` propagates on a wrong passphrase), plus the `.sov2` fixture forwarded byte-for-byte to native decrypt with `golden-test-passphrase` (`:98-124`). Encrypted-byte tamper resistance itself is covered by the native self-test, not a Dart CI test — as the PR body discloses; the Dart-side 1-byte bit-flip test above covers the digest path.
- `_restoreAll` settings/EQ/queue path: covered through the exact code it delegates to — `runStagedBackupRestore` plus the shared version gate — by the T2A/T2B/T2D groups above.

**Missing limb:** `_restoreAll()` the UI method itself still has **zero widget coverage** — the file picker, passphrase prompt, and status-line sync are untested, exactly as the PR-T2D body discloses ("`_restoreAll` itself (file picker, passphrase prompt, UI sync) is still not widget-tested"). The Dart suite also cannot execute native decrypt (mocked storage channel), so the `.sov2` fixture's real decrypt-to-v2-JSON round-trip was verified only by the generator on the builder's VM and remains a Moto G device leg (copy the fixture to Downloads, restore with `golden-test-passphrase`, expect the `New List` / `new-host` state) — still owed, not claimed.

**Verdict: PARTIAL.** Every fixture + restore-path test limb holds; the `_restoreAll()` widget-shell limb does not.

## T2-m6 — STILL OPEN (D-T2-1, Glenn's call — not decided here)

- Current state unchanged from audit #5: `AndroidManifest.xml:30` `allowBackup="false"`, `:33` `fullBackupContent="@xml/sovereign_backup_rules"`, `:34` `dataExtractionRules="@xml/sovereign_data_extraction_rules"`; both rules files exist with the same three exclusions (sharedprefs `sovereign_credentials_v1.xml`, `FlutterSharedPreferences.xml`, file `cookies.txt`). The four store files still transfer via D2D in plaintext (`sentinel_hits.json`, `sentinel_progress.json`, `sovereign_library.json`, `ghost_vectors.bin`) while GhostMemory history, settings, EQ, queue, and all `SecretStore` credentials do not. No PR in the #148–#166 range touched either rules file (verified via PR file lists for #150/#157/#160/#161; #157's body records D-T2-1 as still open, nothing changed).
- Posture still **undocumented anywhere**: no `D2D` / `device-to-device` / transfer mention in `README.md`, `lib/screens/settings_screen.dart`, or `docs/qa/README.md` (grep at `94d604e`). The split remains coherent only by accident, as filed.

## T2-i1 — INFO — Argon2id still does not exist in the repo

- Repo-wide code search (`gh api search/code`, `argon` in `GhostMan612/sovereign_tagger`): **0 hits**. No Bouncy Castle, no libsodium JNI, no KDF dependency beyond platform `PBKDF2WithHmacSHA256`. Recorded as still true; D-T2-2 (PBKDF2-600k vs Argon2id) remains open for Glenn. Not decided here.

## T4Q-M1 — FIXED (host tests; device acceptance still owed) — #152

- `test/config_change_resilience_test.dart` exists at `94d604e` (602 lines) and covers all four surfaces plus the duplicate-collector assertion:
  - **Workbench** (`:262`, test double for `TabWorkbench` — explicitly allowed by the plan): 2 jobs + chain + EQ survive surface-size flips portrait→landscape→portrait and a bare re-pump (`:263`); sensitivity control with a resetting double (`:329`); amp listener delivers exactly once per set across rebuilds (`:344`); sensitivity control proving a build-added listener duplicates deliveries (`:371`).
  - **Library** (`:392`): real `TabLibrary` — search text `'SAMPLE ANCESTOR'` survives rotation and re-pump (`:393`).
  - **Photos grid** (`:423`): real `PhotosScreen` with mocked MediaStore (2 photos) — tile state survives rotation and re-pump (`:424`).
  - **Orb** (`:481`): real `GhostChatOverlay` / `GhostAvatar` — overlay state survives rotation, lifecycle transitions (inactive → hidden → paused → resumed), and re-pump (`:482`).
  - **Duplicate-collector assertion**: the amp-listener exactly-once test (`:344`, `DELIVERIES:2` → `:3` → `:4` across rebuilds, one delivery per set) plus the build-listener sensitivity control (`:371`, deliveries 1 → 3 after a duplicate add).
- Dark-mode limb remains N/A by design (single hardcoded dark theme) — unchanged, not re-litigated.
- **Device acceptance still owed (Glenn-side, Moto G `ZT4222BMWN`):** rotate on each of the four surfaces with a loaded queue / playing track / open overlay; confirm no state reset and no duplicated audio callbacks; kill from recents and relaunch restores playlist + chains. Not claimed from this VM. QA-D14 (device scope / release-gate vs informational) still open.

## T4Q-m1 — FIXED — Idempotent audio-listener init (#153)

- `lib/screens/main_shell.dart:141` `static bool _globalListenerInitialized = false;` with a test-visible getter (`:144`) and `resetGlobalListenerForTest()` (`:147-148`). `initializeGlobalListener()` (`:231`): `if (_globalListenerInitialized) return; _globalListenerInitialized = true;` — second init is a no-op. The 8 bare `.listen()` calls remain bare but are now gated by the single guard — the plan's preferred shape (guard over cancel-and-resubscribe).
- Test (`test/audio_listener_init_test.dart:73`, `'second initializeGlobalListener is a no-op'`): asserts the flag false → true, a `loopMode` delivery fires exactly once per `repeatMode` change, then after a second init the next change still delivers exactly once. See also the new MINOR regression T7-R1 below (guard placement vs the `await` inside init).

## T4Q-m2 — FIXED — Handler dispose + single-construction test (#153)

- `lib/core/audio_handler.dart:42` `final List<StreamSubscription<dynamic>> _subscriptions = [];`, `:46` `subscriptionCount` getter, `:49` `isDisposed`, `:51-57` `dispose()` (idempotent, cancels all 5 subscriptions, clears the list). All 5 constructor subscriptions are stored (`:70`, `:104`, `:109-112`).
- Test (`test/audio_listener_init_test.dart:98`, `'second handler does not double-deliver; dispose cancels subscriptions'`): second handler against the same player does not double-deliver `playbackState` events (`refreshState()` → second gets 1, first gets 0); `dispose()` cancels (count 5 → 0); double-`dispose()` is safe.

## T4Q-m3 — PARTIAL — No process-death restore test, as filed (#152 item 5)

- The test exists: `test/config_change_resilience_test.dart:557` `'detached persist restores playlist and chains'`. It verifies playlist persist-via-`flushNow()` + reload round-trips (playlist, favorites, recent) and that chains restore from a persisted `workbench_chains` prefs value.
- **Missing limb:** `AppLifecycleState.detached` is **never driven in any test** — the word `detached` appears in the test file only in that test's name (verified by grep across `config_change_resilience_test.dart`, `audio_listener_init_test.dart`, `settings_restore_test.dart`). The production branch it would cover still exists unchanged (`lib/screens/main_shell.dart:1206-1211`: `didChangeAppLifecycleState` persists on paused/inactive/**detached** via `AudioService.persistNow()` + `PlaylistStore.flushNow()`). And the chains half is verified from a **hand-written prefs value** (`prefs.setString('workbench_chains', …)` then re-read), not via the real persist path (`_persistChains` / the lifecycle handler). The plan's item 5 allowed "drive `didChangeAppLifecycleState(detached)` … (or call the persist path directly)": the playlist half meets the parenthetical via `flushNow()`; the chains half meets neither, and the `detached` branch itself meets neither.
- **Verdict: PARTIAL.** Playlist persist-and-restore is exercised; chains-from-real-persist and the `detached` branch itself are not.

## T4Q-M2 — FIXED (repo side; first measured run still owed) — #154

- `docs/qa/README.md` + `docs/qa/runs/2026-12-06_example.json` exist at `94d604e`, in the **D15-decided shape**: one JSON file per run at `docs/qa/runs/<date>_<sha>.json` (never rewrite history; a re-measurement is a new file). The README documents the v1.2 M15 field list **verbatim** (`timestamp_utc`, `suite_name`, `device_model`, `android_api`, `git_sha`, `cold_start_ms`, `peak_rss_mb`, `status`) plus the three extensions marked as such (`schema_version`, `test`, `evidence`), with `device_serial` and `note` optional. `status` enum adopted as `pass | fail | flaky | quarantined` (book leaves it unstated; D15 recommendation). Field rules documented with required/optional. The 24h flake SLA is cited from QA v1.2 for flakes only, with D13/QA-R1 retained as the authority for red builds generally — matching the v1.2 amendment (D16).
- The example file is the template only: `git_sha` reads `"example"`, `note` reads `"EXAMPLE — not a measured run. Template row only…"`, `evidence` reads `"example — not a measured run; values copied from the README.md §8 claimed baseline"`. It parses as JSON with all 11 documented fields.
- `README.md:321-330` §8 table: **qualified, not struck** (QA-D13 landed as "qualify"). New provenance footnote at `README.md:332`: *"> **Baseline provenance:** the numbers above are the last *claimed* baseline — no run record backs any of them (no timestamp, device, git SHA, or run attached). The auditable record lives in [`docs/qa/runs/`](docs/qa/runs/) … Until the first measured run lands there, treat this table as a claim, not a measurement."* The numbers themselves (`<850 ms` cold start, etc.) are unchanged.
- **First measured run still owed (Glenn-side, Moto G):** `docs/qa/runs/` contains only the example file — no measured row exists in the tree. Do not claim one does. QA-D11 (book had no timestamp/suite name) is closed repo-side: the format now has `timestamp_utc` + `suite_name` (and `test`).

## Handbook-brief corrections (audit #5 §3) — re-checked, not re-filed

- **C2 OVERTURNED — still holds.** `AndroidManifest.xml:30` `allowBackup="false"`, `:33` `fullBackupContent="@xml/sovereign_backup_rules"`, `:34` `dataExtractionRules="@xml/sovereign_data_extraction_rules"`; both rules files exist with the same three exclusions. Tagger does not have the D2D hole.
- **C4 gap (2) NARROWED — now fully closed in substance.** At `de0942a` 3 of 4 stores were versioned (playlists the exception) and the envelope had only a format version. At `94d604e` all four stores carry a schema version (Sentinel `schemaVersion = 1`, GhostMemory same shape, vector binary header magic + format version 1, playlists `schemaVersion = 1` per T2-M3 above) **and** the envelope carries a manifest with `format_version`, `app_version`, and `created_at` (per T2-M2 above). No finding filed; recorded as closed.

## NEW FINDING (regression from a merged fix)

### T7-R1 — MINOR — Init guard is set before the async init, so a failed first init permanently disables the global listener

`lib/screens/main_shell.dart:231-234`:

```dart
static Future<void> initializeGlobalListener() async {
  if (_globalListenerInitialized) return;
  _globalListenerInitialized = true;
  await PlaybackFx.init(player);
  // … 8 .listen() calls + 3 addListener calls follow
```

The flag is set **before** `await PlaybackFx.init(player)` and before any listener is attached. If `PlaybackFx.init` throws (or any later line in the method throws before the subscriptions are attached), the flag stays `true` and no listener is ever attached — and every later call returns early as a no-op, so there is no retry path: the audio service is silently deaf (no error-stream handling, no queue reloads, no position persistence) for the rest of the process. Pre-guard, the same throw would have been an unhandled async error but a second init call could have recovered; the guard removes that recovery. Sole production call site is `_MainShellState.initState` (`main_shell.dart:1173`), unawaited, so the throw would surface only as an unhandled async error, not a visible failure. No test covers the throw path (`test/audio_listener_init_test.dart` only tests the happy-path second call).

Fix shape (not built here — read-only track): set the flag only after the subscriptions are attached (or reset it in a `catch` and rethrow). Severity MINOR: the throw path is unproven in production (no known `PlaybackFx.init` failure on record), but the failure mode is silent and permanent for the process, and the fix is a two-line reorder.

**Not filed as regressions (checked, no defect):** the retained rollback journal lives in the docs dir (D2D-transferable) but holds the same plaintext store data the stores themselves already transfer — no new exposure class beyond T2-m6; the journal's omission of secrets is deliberate (never plaintext secrets on disk) and is already counted as the T2-M1 limb-3 partial, not double-filed.

## Decisions still open (recorded, never decided)

- **D-T2-1** (D2D posture: exclude-everything vs document the split) — open; rules files untouched, posture undocumented (T2-m6).
- **D-T2-2** (KDF: PBKDF2-600k vs Argon2id) — PBKDF2-600k built; Argon2id not built, 0 repo hits (T2-i1).
- **D-T2-3** (media bundling) — open; backup labelled "indexes only", media still excluded (T2-m2).
- **D-T2-4** (free-space numbers) — built as backup 2× / restore 2.2×; recorded as the built values, not re-decided (T2-m4).
- **D-T2-5** (staging scope: full Pack 5 vs prefs-snapshot minimum) — built as minimum + journal; boot-hook leg open (T2-M1).
- **D-T2-6** (golden fixtures: commit real encrypted archives) — built as committed with synthetic data + throwaway passphrase (T2-m5).
- **QA-D12** (device serials in the log) — the format includes optional `device_serial` and the example carries `ZT4222BMWN`; the decision itself (serials in versioned log vs model-only) is Glenn's — recorded, not decided.
- **QA-D13** (README §8 numbers) — landed as qualify-with-footnote; recorded as the built choice.
- **QA-D14** (rotation-acceptance device scope / release-gate) — open; device pass still owed.
- **QA-D15** (file shape) — decided by Glenn (closeout doc, PR #147): one JSON per run at `docs/qa/runs/<date>_<sha>.json` — built as decided.
- **QA-D16** (build order T4Q1 → T4Q2 → T4Q3) — built in that order; recorded.

## Method and limits

- Read paths: `gh api` blob/tree/PR reads only (primary). File list via `git/trees/94d604e?recursive=1`; contents via `contents/<path>?ref=94d604e`; PR file lists via `pulls/<n>/files`; merge/CI state via `pulls/<n>` + `commits/<merge_sha>/check-runs`; repo-wide Argon2id check via `search/code`. No fetch/clone/rebase/checkout; no repo edits; no flag tripped.
- `spider.py`/`updater.py` never opened (PR-M blocked). The 16 open handbook PRs and #147 were not re-audited (out of scope).
- Python suite: unverified from this VM (no worktree at `94d604e`) — not run, not claimed. Flutter analyze/test: same, unverified locally; CI (`build=success` on all seven in-scope merge commits) is the adjudicator. Device acceptance (Moto G rotation, process-death restore, first measured QA run, nearly-full-disk refusal, golden `.sov2` on-device decrypt) is Glenn-side — recorded as still owed throughout, never claimed.
