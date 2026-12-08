# Sovereign Tagger — Audit #7, Track 3: Security / OSS re-verification

**Track:** 3 (Security/OSS) · **Mode:** read-only. No branches, commits, PRs, pushes, merges, fetches, checkouts, or worktrees created. `spider.py`/`updater.py` never opened (PR-M block). No open decision decided; all D-items recorded as still open. The 16 open handbook PRs and #147 (docs-only) not re-audited.
**Head verified:** `94d604e` (main) · **Baseline:** audit #4 §2 (security lens) + audit #5 §4 (OSS v1.1 delta) + audit #5 §2 S13/S14 residuals, all run against `de0942a` · **Date:** 6 Dec 2026 ~21:20 CST · **Glenn approval:** 6 Dec 2026 ~21:16 CST.
**Method:** `gh api` blob/tree/PR reads (primary); `gh api search/code` for repo-wide `0x53`/`XOR`/`LEGACY_PHASE38_SECRET`/`setUserAuthenticationRequired`/`BiometricPrompt`/`readelf` sweeps; one web search for the 16 KB Play deadline (N5 — stated as checked). The local clone (`~/workspace/tagger-prs/sentinel-slice3/repo`, pinned on `fix/audit2-m4-base ad0e6dd`) was not switched and not needed. No execution-risk flag tripped on this track. The SBOM/license gate itself cannot be run from this VM (no Trivy binary, no CI trigger) — gate files and wiring were verified; CI is the adjudicator.
**Merged PRs in scope:** #149 (OSS5-A), #158 (OSS5-B), #155 (DOC5-A), #148 (SEC4-A), #156 (SEC4-B). All five verified `state: closed`, `merged_at` 6 Dec 2026 (see §1). Target head `94d604e` is 20 merges past `de0942a` (#116 + #148–#166); the `de0942a...94d604e` compare shows no `pubspec.yaml`/`pubspec.lock`/Gradle/requirements changes at all — only the OSS5-A files (`.license-waivers.json`, `LICENSES.md`, `test/python/test_check_license_waivers.py`, `tools/check_license_waivers.py`) touch the dependency/license surface.

## Verdict table

| Item | Verdict | One line |
|---|---|---|
| #149 OSS5-A (license & SBOM gate) | **PARTIAL** | All 4 non-workflow deliverables landed and match the plan; the workflow file itself **did not land** — no gate runs in CI |
| C3 overturn (audit #5 §4(d)) | **HOLDS** (design) | `severity:` kept in the draft + LICENSES.md §6; but no landed workflow file exists to carry the line, so the line is unlanded, not violated |
| D11 SHAs | **UNVERIFIABLE IN REPO / STILL OPEN** | No workflow file to check them against; resolved SHAs stand as draft values only |
| #158 OSS5-B (v1.1 PDF + annotation) | **FIXED** | PDF blob 1,494,330 bytes at the exact path; annotation verbatim at `docs/handbooks/README.md:41` |
| #155 DOC5-A (widened S13) | **FIXED** | Zero present-tense live-XOR claims; every `0x53` hit accounted for |
| #148 SEC4-A (Track 3 limbs: manifest) | **FIXED** | `requestLegacyExternalStorage` removed; `HIDE_OVERLAY_WINDOWS` present |
| #156 SEC4-B (S14, Track 3 part) | **FIXED** | Same finding as audit #5 §2 S14; change is consistent with it (one seam deviation noted, §6) |
| N6 (OSS Pack 9 gate greenfield) | **PARTIAL** | Policy + checker + waivers landed; no CI gate exists, so the gate limb is half-closed |
| N1 (pCloud implicit OAuth) | **STILL OPEN** | Verbatim unchanged at `cloud_pcloud.dart:24,45-52,57-77` |
| N2 (no user-auth binding on Keystore keys) | **STILL OPEN** | Zero `setUserAuthenticationRequired` / `BiometricPrompt` hits repo-wide |
| N4 (CI tag pins, M7, zero gates) | **STILL OPEN** | Tag pins unchanged; M7 holds; `dart.yml` still no `paths:`/`concurrency:`; still zero SBOM gates (OSS5-A workflow absent) |
| N5 (16 KB, no readelf gate) | **STILL OPEN** | Zero `readelf` hits; 1 Feb 2027 Play deadline re-checked via web search 6 Dec 2026 — still live |
| SEC1/SEC2 | **CLOSED — holds** | Zero live-code hits for `0x53` / `LEGACY_PHASE38_SECRET` / XOR fallback in `lib/` + `android/` |
| S3 / S7 / S11 (sample holds) | **HOLDS** | Spot-checked sample only, as tasked; no regression |
| S6 Python half | **STILL OPEN** | By the execution-risk block alone; `spider.py`/`updater.py` not opened |
| S9 / S15 | **STILL OPEN** | Standing, Glenn's call; no verdict change |
| **Regressions found** | **None** | No live-code regression; see §8 for 4 follow-up observations (none is a regression) |

Counts: **FIXED 4** (#158, #155, #148 manifest limbs, #156 S14) · **PARTIAL 2** (#149, N6) · **STILL OPEN 7** (N1, N2, N4, N5, S6-py, S9, S15) · **HOLDS** (SEC1/SEC2 closed; S3/S7/S11 sample) · **REGRESSIONS 0**.

---

## §1 — Merge/CI state of the five in-scope PRs (all verified live via `gh api`)

| PR | Title | State | Merged | Merge commit | Head |
|---|---|---|---|---|---|
| #149 | feat(audit5): license & SBOM gate with GPL carve-out (OSS5-A) | MERGED | 2026-12-06T16:45:58Z | `c381d50a3131406f86273c54ea4e0c07ac4c5c8a` | `f9a06c314e65467b181760ab1426523d45700b79` |
| #158 | docs(audit5): place OSS handbook v1.1 + Pack 10 carve-out annotation (OSS5-B) | MERGED | 2026-12-06T18:08:32Z | `cd25fdfd3b36cd8f490107873fb3fe43c6a5ce13` | `8e52b1c483a7524cf4dcb4597e45e9384995e94a` |
| #155 | docs(audit5): correct widened S13 XOR-doc residual (DOC5-A) | MERGED | 2026-12-06T17:55:50Z | `0a1c12c6335ec8078c8537d3e6c2adbe87a0c748` | `ae400b4482fe809fb17bbc4aea5cd92221071d22` |
| #148 | fix(audit4): end WebView session on close, re-validate redirect hosts, tapjacking guards (S12, N3) | MERGED | 2026-12-06T17:50:26Z | `39a5242320bea3f13ade645af98d6031fe58d629` | `40fcd8876136fdc7575d2452ac0be87d80902a12` |
| #156 | fix(audit4): surface boot-sweep failures in Doctor from persistent state (S14) | MERGED | 2026-12-06T18:13:52Z | `211691960070d06e617a6c9d97fff384480f0ac6` | `9d9afb8744932f7a4706ede8d171e9f0eb7edfae` |

#149 CI at merge: Dart workflow `build` SUCCESS (run 47674067721, completed 2026-12-06T16:43:38Z, merged 16:45:58Z). The Dart job runs `python3 -m unittest discover -s test/python`, which includes the new `test_check_license_waivers.py` — so the checker tests passed in CI on the merge head. (No android-native run: #149 touched no `android/`/`lib/` path.)

---

## §2 — #149 OSS5-A: PARTIAL — the gate's files landed; the gate itself did not

### What #149 actually changed (PR files list, verified)

| File | Change |
|---|---|
| `.license-waivers.json` | added (+1) |
| `LICENSES.md` | modified (+12/−0) |
| `test/python/test_check_license_waivers.py` | added (+246) |
| `tools/check_license_waivers.py` | added (+333) |

**Not in the merge: `.github/workflows/license-sbom-gate.yml`.** The recursive tree at `94d604e` lists exactly two workflow files — `.github/workflows/android-native.yml` and `.github/workflows/dart.yml` — and no `*license*`/`*sbom*`/`*trivy*` workflow anywhere. This matches the plan's own caveat (PR-OSS5-A body: "Glenn applies the workflow file — token-blocked from this VM"), and `LICENSES.md` §6 itself records that the workflow "is applied by Glenn (token-blocked from this VM); the draft with the resolved action SHAs is in the body of the PR that landed this policy." The resume report's "merged" therefore means the non-workflow files merged; **the CI gate does not exist and has never run.** Acceptance limbs (1), (2), (3)–(6) as live-CI behaviours, and (7) (SBOM artifact) are all unmet because there is no workflow to run them — not because the code is wrong. Limb (8) (suite unaffected) holds: Dart CI passed on the merge (see §1).

### (2) `.license-waivers.json` — matches the plan exactly (verified full content at `94d604e`)

- Exactly 2 entries, each with `license` + `justification` + `reviewer` ("Glenn (GhostMan612)") + `expires` ("2027-06-06"):
  - `pkg:pub/ffmpeg_kit_extended_flutter@0.6.2`, `GPL-3.0` — "Own GPL-by-design build: ffmpeg_kit_extended_flutter is the GPL-licensed FFmpegKit extended variant Tagger deliberately ships; GPL-3.0 is the app's own license family."
  - Path entry `android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt`, `LGPL-2.1-or-later` — "Vendored jaudiotagger port (net.jthink:jaudiotagger:3.0.1, LGPL-2.1-or-later) scoped to this single file; no PURL exists for vendored source."
- Top-level `policy` string states the never-waivable set (AGPL-*, SSPL-*, CC-BY-NC*, NOASSERTION) and that Mutagen is deliberately NOT pre-waived pending the first gate run's SBOM PURL (D12-c). **Mutagen is absent from the waivers list — verified** (no `mutagen` string in the file).
- Note: `version: 1` and the `policy` preamble are small additions beyond the plan's entry shape; both are consistent with the plan, not deviations.

### (3) `tools/check_license_waivers.py` — logic verified by full read (333 lines), not just existence

Stdlib-only (`argparse`, `json`, `sys`, `datetime.date`, `pathlib`) — verified. Fail-closed behaviour confirmed in the code:

- **Gating set** (`gated_findings`): every HIGH/CRITICAL finding, plus every UNKNOWN/NOASSERTION license finding whatever its severity, plus every severity-`UNKNOWN` entry.
- **Unwaived → fail:** no matching waiver ⇒ `::error::` + exit 1.
- **Expired waiver → fail**, checked in the waiver loop even when no finding references the waiver (`if waiver["expires"] < today: failures.append(...)`); an expired waiver covering a finding does not also emit a pass-warning (the findings loop `continue`s after the expiry failure).
- **Never-waivable → fail even if waived:** `is_never_waivable` (`AGPL-`/`SSPL-`/`CC-BY-NC` prefixes, exact `NOASSERTION`) is checked *before* the waiver lookup, so a waiver entry cannot admit one.
- **License mismatch → fail:** `waiver["license"] != finding["license"]` is a failure.
- **PURL/version mismatch → fail:** with `--sbom`, a waiver PURL absent from the SBOM's components is a stale-waiver failure; without `--sbom`, a waiver fails when the same package name appears in the Trivy output under a different version. Bad input (missing file, malformed JSON, bad waiver shape, bad date) exits 2.
- **Waived → pass with `::warning::`** (`waived license finding: ... covered by waiver (reviewer ..., expires ...)`).
- **Test coverage** (`test/python/test_check_license_waivers.py`, 15 tests, all named for the acceptance limbs): `test_waived_gpl_finding_passes_with_warning`, `test_unwaived_gpl_finding_fails`, `test_agpl_fails_even_with_waiver`, `test_cc_by_nc_fails_even_with_waiver`, `test_noassertion_fails_even_with_waiver`, `test_unknown_license_fails_without_waiver`, `test_expired_waiver_fails`, `test_expired_waiver_fails_with_no_finding`, `test_version_bumped_waived_dep_fails`, `test_stale_waiver_fails_when_sbom_given`, `test_sbom_present_waiver_passes`, `test_waiver_license_mismatch_fails`, `test_clean_report_passes`, `test_path_waiver_matches_pkg_path`, `test_shipped_waivers_file_loads_and_is_live`. These ran green in CI on the #149 merge (Dart job, §1).
- **Precision note (not a failure):** the plan's workflow step invokes the checker as `python3 tools/check_license_waivers.py --trivy trivy-licenses.json --waivers .license-waivers.json` — **without `--sbom`**. In that mode the stale-waiver check is the weaker one (fails only when the same package name appears under a different version; a waiver for a dependency Trivy did not report at all is a warning, not a failure — the docstring says so honestly). If/when Glenn applies the workflow, passing `--sbom sbom.cdx.json` would get the strict check. Flagged for the follow-up, not counted against #149.

### (4) `LICENSES.md` §6 — present, reconciles Pack 10 as planned (verified via the #149 diff, +12 lines)

New section `## 6. SBOM License Gate & GPL Carve-Out Policy` states: GPL-* blocked unless waived (exact PURL or repo path + license + justification + reviewer + expiry); AGPL-*/SSPL-*/CC-BY-NC*/NOASSERTION blocked unconditionally with no waiver path; Trivy is the detector (`severity: HIGH,CRITICAL`, report-only JSON) and `tools/check_license_waivers.py` is the fail-closed policy (fails on unwaived HIGH/CRITICAL or UNKNOWN/NOASSERTION, expired waivers, never-waivable findings, license mismatch, PURL/version mismatch; waived findings pass with `::warning::`); current waivers listed; Mutagen deliberately NOT pre-waived (D12-c); workflow applied by Glenn; "The book's own text is not altered; this document is the authority for Tagger."

### (5) Nothing in the merged code contradicts the carve-out — verified

- Root `LICENSE` is still the full GPL-3.0 text (`LICENSE:1-5`: "GNU GENERAL PUBLIC LICENSE / Version 3, 29 June 2007") — GPLv3-by-design posture unchanged.
- `pubspec.yaml:17` still `ffmpeg_kit_extended_flutter: ^0.6.2`; `pubspec.lock:187-196` still resolves it to `version: "0.6.2"` (hosted, pub.dev). The `de0942a...94d604e` compare contains no `pubspec*`/Gradle/requirements change at all, so **no new GPL dependency was introduced in the 20-merge window**, waived or otherwise. The only waiver PURL (`pkg:pub/ffmpeg_kit_extended_flutter@0.6.2`) matches the locked version exactly.

### What is missing (the PARTIAL limb)

- `.github/workflows/license-sbom-gate.yml` — absent at `94d604e`. Consequently: no `name: License & SBOM Gate`, no `on: [pull_request, push]`, no `permissions:`, no checkout/sbom-action/trivy-action steps, no checker step runs in CI, no `sbom.cdx.json` artifact is produced. The D11 SHAs therefore exist only as draft values (in the PR-OSS5-A body and audit #5 §4(b)), not as landed pins — see §3.

---

## §3 — C3 overturn + D11 SHAs

- **C3 OVERTURNED — holds.** Nothing at `94d604e` re-litigates it: `LICENSES.md` §6 and the PR-OSS5-A draft both keep `severity: "HIGH,CRITICAL"` with `scanners: "license"` (the audit #4 PR-SEC4-F "drop the `severity:` line" instruction stays superseded). The checker is written on the same premise (it gates on HIGH/CRITICAL + UNKNOWN/NOASSERTION). No landed file contradicts the overturn.
- **The two narrow residuals are still open, unchanged:**
  1. GPL-3.0's default Trivy category (restricted/HIGH) is still secondary-sourced only (fremforge); Trivy's built-in `expression.RestrictedLicenses` contents were not read by this track either — no new evidence either way.
  2. Whether `exit-code: 1` fires on a license-only SBOM scan is still unverified — and it is now doubly moot as a live question, because (a) the gate runs Trivy report-only (`exit-code: 0`) by design, and (b) there is no landed workflow to run it in. The checker remains the designated fail-closed point, but it currently has no CI invocation.
- **D11 SHAs — cannot be verified in a landed workflow (no file).** The resolved SHAs from audit #5 §4(b) stand as the draft values and were not re-resolved here (no landed file to check them against): checkout v4.2.2 `11bd71901bbe5b1630ceea73d27597364c9af683`, sbom-action v0.24.4 `dfcb83b97731532d72be422cbc51ee64adb6fd56`, trivy-action v0.36.0 `ed142fd0673e97e23eac54620cfb913e5ce36c25`. **D11-a (adopt the resolved SHAs?) and D11-b (checkout v7.0.1?) remain open decisions — not decided here.** The draft in the PR-OSS5-A body uses exactly the three SHAs above.

---

## §4 — #158 OSS5-B: FIXED

- **PDF blob:** `docs/handbooks/oss_licensing_compliance_sbom_complete_masterbook_v1_1.pdf` exists at `94d604e`, blob size **1,494,330 bytes** (tree entry SHA `33448c940c271e5de37358ee374d4ebeee76d2b5`) — exactly the expected size. (The v1 PDF `oss_licensing_compliance_sbom_complete_masterbook_0_zd9d.pdf` is no longer in the tree — swapped out, as planned; its filename survives only as historical text in the README.)
- **Annotation verbatim** at `docs/handbooks/README.md:41` (blockquoted, directly under the C5 PARTIALLY FIXED bullet that cites Pack 10):
  > Tagger is GPLv3-by-design: Pack 10 Rule 9 / decoder row apply with the `.license-waivers.json` carve-out (own GPL-3.0 only); AGPL/CC-BY-NC/NOASSERTION remain unconditional blocks.
  Character-for-character match with the plan wording.
- **Exact PDF path for the #144 rebase follow-up (doc stream):** `docs/handbooks/oss_licensing_compliance_sbom_complete_masterbook_v1_1.pdf`. #158's files were exactly the PDF add + `docs/handbooks/README.md` (+25/−0). #144 itself was not touched.
- **Observation (not a verdict change):** the same README section now carries stale C3 wording that contradicts the audit #5 overturn — the v1 notes say Pack 9's `severity: "HIGH,CRITICAL"` combination "is suspect (license findings carry no severity) — verify before copying", and the v1.1 notes say "**C3 STILL WRONG** — `severity: "HIGH,CRITICAL"` retained verbatim next to `scanners: "license"`". Both lines were accurate when written (pre-overturn) but are now wrong as live guidance, sitting two lines from the annotation. Worth a one-line correction in the doc-stream follow-up; it does not fail #158's acceptance criteria (PDF size + annotation verbatim + placement-note scope).

---

## §5 — #155 DOC5-A (widened S13): FIXED

All six target files verified at `94d604e`. Zero present-tense claims that XOR `0x53` is the live backup encryption remain in live docs.

| File:line (baseline) | Current state at `94d604e` |
|---|---|
| `.opencode/agents/sovereign-library-widget.md:87` | Now: "Backup/Restore (SOV2 AES-256-GCM encrypted JSON)" — fixed (was "XOR `0x53` encrypted JSON"). |
| `.opencode/agents/sovereign-library-widget.md:107` | Now: "**SOV2 AES-256-GCM encryption** (same as config export; legacy XOR `0x53` removed in PR-L)" — fixed + annotated. |
| `.blueprints/CURRENT_STATE.md:205` (App identity) | Now: "**Backup/Restore (SOV2 AES-256-GCM encrypted JSON)**" — fixed. |
| `.blueprints/CURRENT_STATE.md:216` (main.dart line) | Now: "`FFmpegKitExtended.initialize` + legacy-token migration (`migrateLegacyTokens`)" — fixed. |
| `.blueprints/CURRENT_STATE.md:133,139` (historical phase-delta) | Both now carry "(removed in PR-L)" / "rejected outright (removed in PR-L); no migration parse path remains" — correctly annotated as history. |
| `.blueprints/ROADMAP.md:455,463` | Both now carry "(removed in PR-L)" — correctly annotated as history. `:311` also: "(SOV2 AES-256-GCM encrypted; XOR removed in PR-L)". |
| `.blueprints/SESSION_HANDOFF.md:426,427,440` | All now carry "(removed in PR-L)" — correctly annotated as history. `:441` likewise. |
| `SECURITY.md:64-66` | Still annotates the removal correctly (verified: `:64` "never fall back to plaintext or legacy XOR", `:65` "`LEGACY_PHASE38_SECRET` … removed", `:66` "Legacy XOR Fallback Removed (PR-L, audit-2)… the only remaining `0x53` reference is the rejection-test fixture"). No change needed, none made. |
| `README.md:309` | Still correct (verified: "Authenticated AES-256-GCM … Legacy single-byte XOR (`0x53`) + Base64 backups are no longer importable."). |

**Every `0x53` hit repo-wide accounted for** (`gh api search/code`, 9 files): the rejection-test fixture `test/backup_crypto_test.dart:23-24` (`bytes.map((b) => b ^ 0x53)`, expected and correct); the "removed in PR-L" annotations above (`SECURITY.md`, `README.md`, `.blueprints/*`, `.opencode/*`, `AGENTS.md:71`, `.blueprints/ARCHITECTURE.md:9`); and **two dated historical audit reports** — `docs/remote-audit-2026-11-11.md:67` (describes XOR as live *at that audit's date*, 11 Nov 2026) and `docs/adversarial-audit-2026-12-04.md:44` (describes the XOR fallback as live *at that audit's date*, 4 Dec 2026). These are frozen dated records of past state, not present-tense claims about the live system; the DOC5-A acceptance criterion is met in substance. (Same accounting for `LEGACY_PHASE38_SECRET`: 5 files, all docs/audit reports in removal contexts; zero hits in `lib/` or `android/`.) False positives checked and dismissed: `lib/tabs/tab_forge.dart` hits are `fixOriginal` (contains "xOr"); `StorageBridge.kt:1314` is `getColumnIndexOrThrow` (contains "xOr").

**Attribution (SEC4-A vs DOC5-A):** #148's files were only `AndroidManifest.xml`, `MainActivity.kt`, `tagger_web_screen.dart` — it did **not** touch `.opencode/` or `.blueprints/`. #155's files were `.opencode/agents/sovereign-library-widget.md`, `.blueprints/CURRENT_STATE.md`, `.blueprints/ROADMAP.md`, `.blueprints/SESSION_HANDOFF.md`, `.blueprints/ARCHITECTURE.md`, `AGENTS.md`. So DOC5-A (#155) fixed **all** the S13 lines; SEC4-A's plan body listed the `.opencode` lines in scope, but the built #148 PR did not touch them. No double-fix, no conflict.

---

## §6 — #148 SEC4-A (Track 3 limbs) and #156 SEC4-B (S14)

### #148 SEC4-A — manifest limbs: FIXED (WebView/tapjacking code verdicts are Track 2's, not duplicated here)

`AndroidManifest.xml` at `94d604e` (verified full file):
- `requestLegacyExternalStorage="true"` — **gone**. The #148 manifest diff is exactly `+1/−1`: the permission line added, the attribute removed.
- `HIDE_OVERLAY_WINDOWS` — **present**: `<uses-permission android:name="android.permission.HIDE_OVERLAY_WINDOWS" />` (permission block, after `FOREGROUND_SERVICE_MEDIA_PLAYBACK`).
- No other manifest change in the diff. (S13 consistency: see §5 attribution — #148 did not touch the doc lines; #155 did.)

### #156 SEC4-B (S14) — FIXED (Track 3 part: finding identity + consistency)

- **Same finding confirmed:** the audit #5 §2 S14 residual (registry entry exists but dead in production — `secret_store.dart:52-54` swallows per-key failures into a `debugPrint`, `main.dart:32-35` reports only successes, `diagnose()` matches a pasted log string that can never fire from a release logcat) is the finding #156 addresses. The #156 diff touches exactly the S14 surface: `lib/core/secret_store.dart` (+23/−2), `lib/main.dart` (+4/−3), `lib/screens/settings_screen.dart` (+18/−0), `android/app/src/main/python/sovereign_yt/doctor.py` (+1/−1), plus tests (`test/secret_store_migration_test.dart` +25/−4, `test/doctor_state_test.dart` +22/−0, `test/python/test_doctor_registry.py` +8/−1).
- **Change is consistent with the audit #5 §2 S14 description:** `migrateLegacyTokens` now returns a `({List<String> migrated, Map<String, String> failed})` record instead of just the migrated list (`secret_store.dart:56-58,71-75`); per-key failures are collected in `failed[key] = e.toString()` (the `debugPrint` line remains only as a debug aid); `main.dart:32-36` persists them via `SecretStore.recordBootSweepFailures(prefs, sweep.failed.keys.toList())` under prefs key `secret_store_boot_sweep_failed_keys`; `_runDoctor` in `settings_screen.dart` (hunk at `:1105`) injects a `DoctorPatchId.secretStoreBootSweepFailed` hit from that persistent state when the registry has no such hit; `doctor.py:51` registry text was updated to describe the persistent-state path instead of log-string matching.
- **Seam deviation from the plan body (noted, not a failure):** PR-SEC4-B's plan said "surfaces them via `DoctorState.secretStoreBootSweepFailed` (persistent state, not log-signature-based)". The built fix does not add a `DoctorState` sealed variant (no `doctor_state.dart` change in #156); it injects a `DoctorPatchId.secretStoreBootSweepFailed` hit from the prefs key in `_runDoctor`. Same outcome the acceptance criterion requires (forced migration failure appears in Doctor on next boot, from persistent state, not a log signature) via a different seam. Device/Dart-run confirmation of the acceptance is CI's adjudication; the tests added cover the new return shape and the registry.
- Track 2 owns the code verdict for SEC4-B; this section records only the finding-identity confirmation and consistency note, per scope.

---

## §7 — N1, N2, N4, N5, N6, SEC1/SEC2, holds, S6, S9/S15

### N1 — STILL OPEN (pCloud implicit OAuth + unverified custom scheme)
Verbatim unchanged at `94d604e`, `lib/core/cloud_pcloud.dart`: `:24` `static const String _tokenFlow = 'token';` · `:45-52` `buildAuthorizeUrl()` builds the authorize URL with `'response_type': _tokenFlow` · `:57-76` `parseAuthRedirect` parses the token from the URL fragment (`uri.fragment`, `params['access_token']`) · `:77` `_call` still sends the token as the `auth` query param (`<String, String>{'auth': CloudSettings.token, ...params}`). Manifest still carries the `sovereigntagger://pcloud` VIEW intent-filter. SEC4-C was not built (Glenn's call) — no PKCE, no Custom Tabs, no verified App Link. Unchanged from audit #4.

### N2 — STILL OPEN (no user-auth binding on Keystore keys)
`StorageBridge.kt` key generation (`getOrCreateKeystoreKey`, `:77-103`) still StrongBox→TEE with no `setUserAuthenticationRequired`: the StrongBox spec sets only block mode / padding / key size / StrongBox-backed, the TEE fallback the same. Repo-wide code search: **0 hits** for `setUserAuthenticationRequired`, **0 hits** for `BiometricPrompt`. SEC4-D was not built (Glenn's call). Unchanged from audit #4.

### N4 — STILL OPEN (CI tag pins, M7, zero secret/SBOM/manifest gates)
Verified full content of both workflows at `94d604e`:
- **`.github/workflows/dart.yml`:** still tag-pinned (`actions/checkout@v4`, `subosito/flutter-action@v2`); still `pull_request: branches: [main]` with **no `paths:` and no `concurrency:`** — M7 holds exactly as filed. Steps unchanged (`flutter analyze --no-pub --no-fatal-infos`, Python doctor tests, `flutter test --no-pub`). Zero gitleaks/semgrep/Trivy/SBOM/manifest-gate steps.
- **`.github/workflows/android-native.yml`:** still tag-pinned (`checkout@v4`, `setup-java@v4`, `flutter-action@v2`); still has `paths:` + `concurrency:` + the unsigned-release-fails-closed step. Its "Inspect packaged ABI" step lists packaged `.so` files and SHA-256s the APK but performs **no alignment/readelf check** (see N5).
- **"Zero SBOM gates" limb — unchanged:** the OSS5-A workflow did not land (§2), so there is still no SBOM/license gate in CI. The landed waivers + checker + policy are dormant files with no CI invocation.
- **M7 patch still exists, unapplied:** `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` (636 bytes, 4 Dec 2026) — verified present; its content removes `branches: [main]` from `pull_request:` in both workflows. **Not applied here.**

### N5 — STILL OPEN (16 KB: no readelf gate; FFmpegKit AAR alignment unverified)
- Repo-wide code search: **0 hits** for `readelf`. Neither workflow has a readelf/`p_align` gate (android-native.yml's ABI step only lists `.so` files). FFmpegKit AAR `.so` alignment remains unverified from this VM.
- **Play deadline re-checked via web search, 6 Dec 2026 — still standing:** Google's "Support 16 KB page sizes" guide (developer.android.com/guide/practices/page-sizes, last updated 2026-09-16) still states: all apps targeting Android 15 (API 35)+ must support 16 KB pages on 64-bit devices on Google Play, and **starting February 1, 2027, app updates that don't support 16 KB memory page sizes cannot be released**. Corroborated by multiple secondary sources checked Nov–Dec 2026. The date has moved before; Play Console remains the authoritative check before release.

### N6 — PARTIAL (OSS Pack 9 gate greenfield, superseded by OSS5-A)
The OSS5-A mechanism landed in its non-workflow form (waivers + checker + LICENSES.md §6, all verified in §2), so the "carve-out designed" half is closed. The "gate exists in CI" half is not — no workflow, no SBOM generation, no Trivy run. **PARTIAL, not CLOSED.** Closing it requires Glenn applying the workflow file (or an equivalent gate landing).

### SEC1/SEC2 — CLOSED, holds
Zero live-code hits for `0x53`, `LEGACY_PHASE38_SECRET`, or any XOR fallback in `lib/` + `android/` at `94d604e` (code-search sweeps in §5; the only `0x53` code hit is the rejection-test fixture `test/backup_crypto_test.dart:23-24`). Boot sweep still present: `lib/main.dart:32-36` calls `SecretStore.migrateLegacyTokens(prefs)` and now also persists failures (`recordBootSweepFailures`) — the sweep itself is intact, with S14's observability fixed around it (§6). **No regression.**

### S2/S3/S4/S5/S7/S8/S10/S11 — sample holds (S3, S7, S11 spot-checked as tasked)
- **S3 HOLDS:** `lib/core/embedding_model.dart:334-348` still re-attaches the HF Bearer only via `bearerTokenForHost` inside `openFollowingSecureRedirects` (`headersFor` builds the header from `bearerTokenForHost(cleanToken, uri.host, isHuggingFaceAuthHost)`).
- **S7 HOLDS:** `android/app/proguard-rules.pro:98-112` still strips `Log` v/d/i/w/e/wtf via `-assumenosideeffects`; `build.gradle` `minifyEnabled true` unchanged in the compare (no build file changed in the window).
- **S11 HOLDS:** `spec.clearPassword()` still in `finally` — `StorageBridge.kt:derivePassphraseKey` (`try { return SecretKeySpec(...) } finally { spec.clearPassword() }`). Lines shifted slightly from the audit #4 citation (`:108-112` → now in the same function); same shape. (S2/S4/S5/S8/S10 were not individually re-read this track — the task specified a sample; no claim is made about them beyond the baseline holds.)

### S6 Python half — STILL OPEN (by the block alone)
`spider.py:_get` redirect validation remains open under the execution-risk flag. `spider.py`/`updater.py` were not opened on this track, per the PR-M block; no file read was attempted. Recorded as still open by the block alone, no new evidence.

### S9/S15 — STILL OPEN (Glenn's call)
No verdict change. S9: pCloud token-as-query-param (`cloud_pcloud.dart:77`) still present — see N1. S15: zero `FLAG_SECURE` hits was the baseline; not re-swept as a finding (standing decision, not buildable).

---

## §8 — Decisions still open (recorded, not decided)

- **D11-a** adopt the resolved SHAs? **D11-b** checkout v7.0.1? (No landed workflow to apply them to; draft values in §3.)
- **D12-a** checker (primary) vs Rego `--ignore-policy` (alternative)? **D12-b** gate trigger `[pull_request, push]` vs PR-only? **D12-c** Mutagen: waive by PURL once the first SBOM names its version, or pin first? **D12-d** Pack 10 annotation wording (landed verbatim in #158, but the approval itself is Glenn's — the annotation is placed, the decision is recorded as his to ratify or amend).
- **D3** confirm the C3 correction (keep `severity:`) — the design keeps it; Glenn's confirmation still open as a decision item.
- **D10** SBOM-per-release (attach `sbom.cdx.json` to releases) — cannot proceed until the gate workflow exists.
- **N1** PKCE/App Link + pCloud console change; **N2** biometric Class 3 gate; **C4** SHA-vs-tag; **C9** release practice — all still open, unchanged.

## §9 — Follow-up observations (none is a regression; none is a new finding)

1. **#149 follow-up: apply the workflow file.** The gate is designed, coded, tested (15 tests, CI-green), and policy-documented — but unwired. Until `.github/workflows/license-sbom-gate.yml` lands (Glenn applies), Tagger has a license policy with no enforcement, and the first real SBOM (and the Mutagen PURL, D12-c) does not exist. This is the single most consequential open item in this track.
2. **Checker invocation should pass `--sbom sbom.cdx.json`** when the workflow is applied, to get the strict stale-waiver check (§2 precision note). The plan's draft step omits it.
3. **Correct the stale C3 wording in `docs/handbooks/README.md`** (§4 observation) — two lines now contradict the overturned C3 premise, adjacent to the new annotation.
4. **#156 seam note for the record:** the S14 fix injects via `DoctorPatchId` in `_runDoctor` rather than the `DoctorState` sealed variant the plan named (§6). Same outcome; if a future audit expects the `DoctorState` variant, it will not find it.

## §10 — Sources

- Baselines: `~/workspace/your_files/sovereign-tagger-adversarial-audit-4-2026-12-05.md` (§2, §8 batches 5/6/15/16, Appendix); `~/workspace/your_files/sovereign-tagger-adversarial-audit-5-2026-12-05.md` (§4 OSS delta, §7 PR-OSS5-A/PR-OSS5-B/PR-DOC5-A plans, §2 S13/S14 residuals).
- Plan bodies: `~/workspace/tagger-prs/audit5/pr-bodies/pr-oss5a-license-gate-body.md`, `pr-oss5b-placement-body.md`, `pr-doc5a-s13-docs-body.md`; `~/workspace/tagger-prs/audit4/pr-bodies/pr-sec4-a-webview-tapjacking.md`, `pr-sec4-b-boot-sweep-failure.md`.
- Live evidence: `gh api` tree (`94d604e?recursive=1`), PR records + files lists + patches (#148, #149, #155, #156, #158), file contents at `ref=94d604e`, `gh api search/code` sweeps, `gh pr view 149 --json state,mergeable,mergeStateStatus,statusCheckRollup`, compare `de0942a...94d604e`, and one web search (16 KB deadline, developer.android.com).
- M7 patch: `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` (636 bytes, verified present, not applied).
