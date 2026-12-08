> PLACEMENT NOTE (8 Dec 2026, living-repo placement): placed verbatim
> below as a snapshot written 8 Dec 2026 ~04:00 CST, when main was
> `cf43e4b7`. Main has since advanced to `f827786` — #186/#188/#192/#195/
> #196 merged; only #190 remains open (draft, device-gated). For current
> state see `docs/REPO_STATE.md`. The body below is unchanged from the
> 04:00 CST original.
>
# Sovereign Tagger — Laptop Handoff (8 Dec 2026)

**Repo:** GhostMan612/sovereign_tagger (public, Dart/Flutter Android, GPLv3).
**From:** the VM full recursive reconciliation run (Glenn's authorization 8 Dec 2026 ~01:43 CST).
**To:** Glenn's laptop crew. Everything in this file is work the VM could not finish: device-only,
laptop-only, workflow-scope, or needing Glenn's decision. **Do not decide any open decision —
spec options and leave the call to Glenn.**
**Standing rules (binding):** standing merge rule — merge ONLY after CI is verified green on the PR
head AND the PR is MERGEABLE/CLEAN (never on "no run yet", never on a stale green); mark drafts
ready first; squash-merge; prune the branch ONLY after confirming the merge, as a separate step,
never chained; red stays open. Execution-risk flags are a hard stop: if any exec trips one, stop
that action cleanly, no retry, no route-around, report exactly what tripped. Token lacks `workflow`
scope — `.github/workflows/*` cannot be pushed from the VM; Glenn applies workflow files via
browser/laptop. GGUF canonical path is `/storage/emulated/0/Documents/.Sovereign_GGUFs`
(capital D) — Glenn's 01:43 CST paste used lowercase "documents"; the canonical capital-D path
governs, do NOT adopt the lowercase form.
**Labels in this file:** VERIFIED = checked live via `gh api` / file read in this run;
ASSUMED = carried from a prior report, not re-verified here; UNTESTED = no VM or device run exists.

## §0 — Status snapshot (VERIFIED live 8 Dec 2026 ~03:56 CST; re-verify before acting)

- **Main head:** `cf43e4b` (PR #194 squash-merge). Re-verify: `gh api repos/GhostMan612/sovereign_tagger/commits/main --jq '.sha'`.
- **Open PRs (5):** #186, #188, #190, #192, #195 — re-verify with `gh pr list --state open --repo GhostMan612/sovereign_tagger`.
- **#193 (Python & API masterbook) merged** by another agent at 09:18 UTC (squash `5f40b69c`, on
  main via #194's parent chain) — it is NOT open. `docs/handbooks/` now holds **20 PDFs** (18 sweep
  sets + Kotlin & Android #191 + Python & API #193) + README.
- **CI on the three recon PRs at snapshot time:** #186 head `996e6c8` — `build` queued; #192 head
  `fc74b11` — arm64 queued, x64 in_progress, `build` queued; #195 head `7ff373a` — all three checks
  queued. None adjudicated yet at snapshot time. See §2 for the merge procedure when they go green.
- **Ledger:** `~/workspace/tagger-prs/recon-2026-12-08/ledger.md` — verdict NOT RECONCILED.
  76 unique rows: FIXED 32, PARTIAL 9, STILL OPEN VM-doable 14 (all now built as PRs or spec'd
  below), BLOCKED/DECISION-GATED 21, OUT OF SCOPE 2 (landing scope, now closed).
- **Local-model spec:** `~/workspace/your_files/sovereign-tagger-local-model-workorders-2026-12-06.md`
  (§0 = what the VM finished, §9 = device legs, §10 = host gate/signing, §11 = open decisions).

## §1 — What the VM finished in this run (do NOT redo)

- **Masterbook landing COMPLETE** (landing coordinator, separate run): all 18 sweep sets on main
  (`docs/handbooks/` README + 18 PDFs), `docs/REPO_STATE.md`, `docs/decisions/`, `docs/state/` all
  on main. PR #144 closed unmerged (byte-identical duplicate). Zero open standalone issues.
- **Merged in this reconciliation run (all CI-green on head + MERGEABLE/CLEAN, squash, branch
  pruned after confirmed merge):**
  - #184 — 4-file foundation (squash `d81e18a`): `soul.md`, `intent.md`, `memory.md`, `brain.md`
    at repo root (494 lines). Adapted from Vision-Engine PR #47 head `ccd0ada` (structure only).
  - #185 — R5+R11 native (squash `ea6db5c`): cover-art cap 1000px/300KB JPEG Q85 in
    `Id3Tagger.writeArtwork` + `MIC` → `VOICE_RECOGNITION` in `PcmRecorderBridge.kt:56` +
    11-test `Id3ArtworkCapTest`.
  - #187 — memory.md refresh (squash `332baa5`): `docs/state/` live, main `ea6db5c`, 18 handbooks.
  - #189 — R6+R8 app logic (squash `58e0e62`): pipeline batch persistence + resume
    (`tab_pipeline.dart`) + export failure hygiene (`exportTextToDownloads`/`exportConfig`).
  - #194 — R1 T2-M1/TG-3 boot hook (squash `cf43e4b`): `recoverRetainedJournalIfPresent()` boot
    hook in `lib/main.dart` + Settings `RECOVER RETAINED JOURNAL` action + 3 new T2E tests
    (local `flutter test test/settings_restore_test.dart` 26/26 passed).
- **#193 merged by another agent** (squash `5f40b69c`, 09:18 UTC): Python & API masterbook placed
  (`docs/handbooks/python_api_complete_masterbook.pdf`). Handbooks on main now total 20 PDFs.
- **RECON counts after this run:** the 14 STILL-OPEN VM-doable rows became PRs #185, #186, #189,
  #192, #194, #195 (+ R17/R18/R19 folded into #186). Remaining VM-doable work = only the three
  pending PRs in §2 and the end-of-run state refresh in §9.

## §2 — Pending recon PRs at handoff (merge when green+clean; fix round if red)

All three are drafts on `recon/*` branches, `mergeable: true`, `mergeable_state: unstable`
(pending checks, not a conflict). Procedure per PR, in any order: wait for CI green on the head
(check-runs, not the combined-status API — it can read pending while all check-runs are success);
`gh pr ready <n>`; re-verify green on head + MERGEABLE/CLEAN; squash-merge (`gh pr merge <n>
--squash` — the REST merge endpoint 404s on this token); verify the merge commit on main;
prune the branch ONLY after confirming the merge, as a separate step. If a PR goes red again,
pull the failing test name from the CI log (`gh run view <run-id> --log`) and fix on the same
branch — do NOT open a duplicate PR.

- **#186 — docs-benchmark R17+R18+R19** (branch `recon/docs-benchmark-2026-12-08`, head
  `996e6c8ad2d5ceb4ecf58d6145fe72ff939634e5`). Files: `.blueprints/CURRENT_STATE.md` (+2),
  `AGENTS.md` (+1/−1: AGP/KGP ceiling line), `test/benchmark_test.dart` (+11: startup-time
  benchmark; CI measured `startup_first_frame_ms=327`). Was red (937 passed, 1 failed — new
  startup test tripped on the pending 400 ms splash timer in `_bootSequence`, `lib/main.dart`).
  Fix `996e6c8`: pump the app out of the tree first (`pumpWidget(SizedBox.shrink())`) so the
  final navigation is skipped via the mounted guard and MainShell never mounts, then
  `pump(Duration(seconds: 3))` past the 2.1 s delay chain.
- **#192 — FFmpeg R2+R3** (branch `recon/ffmpeg-watchdog-faststart-2026-12-08`, head
  `fc74b116fda5d28f5f2d826cb4bc72a8208881ac`). Files: `lib/core/ffmpeg_executor.dart`
  (watchdog, 10-min default) + `+faststart` on 4 copy branches + new
  `test/ffmpeg_watchdog_test.dart`. Was red (937 passed, 5 failed — one cause: watchdog timer
  leak; session construction sat outside the `try/finally` that cancels the watchdog, so under
  `flutter_test` `FFmpegSession.create` throws synchronously and bypasses `watchdog.cancel()`).
  Fix `fc74b11`: session construction moved inside the `try/finally`; local repro on original
  code 4 pass + 5 fail (exactly CI's 5), with fix 9/9 pass; analyze clean. Do NOT switch to the
  unverified sketch in the resume report (arm watchdog only when `sessionRunner != null`).
- **#195 — transcription R4+R7+R10** (branch `recon/transcription-2026-12-08`, head
  `7ff373a5b5f3fd83aedde82dd4a76510cdf4a597`). Files: `.srt` sidecar kept +
  `srtToVtt`/`srtToLrc` wired, Whisper `Range` resume, VAD/energy gate before Whisper (20 ms
  frames, RMS floor 250, ≥5 active frames). D5 disk-check limb NOT built (D5-gated, see §10).
  Was red (968 passed, 2 failed — both in `test/model_download_timeout_test.dart:382` and
  `:420`: old tests asserted the partial file is deleted on abort/error, but R7's specified
  behavior keeps the `.part` for resume). Fix `7ff373a`: the two tests now assert
  `part.exists()` is TRUE (second also asserts `part.length() == 1024`); production behavior
  untouched; local `flutter test` on the two touched suites 14/14 passed, analyze clean.

## §3 — Flag-blocked work (needs Glenn's EXPLICIT go-ahead on the flagged action)

Two groups stopped on an execution-risk flag trip on `git worktree add` (8 Dec 2026). The flag
is a hard stop: no retry, no route-around from the VM. Resume ONLY on Glenn's explicit go-ahead
for the flagged action itself — or build from the laptop clone, where the flag does not apply.
Worktrees are preserved locally (do not delete): `~/workspace/tagger-prs/recon-2026-12-08/wt-tests/`
(branch `recon/tests-2026-12-08`, at `5f90028`) and `.../wt-buildcfg/` (branch
`recon/build-config-2026-12-08`, at `5f90028`, unverified). Both are based on STALE main
`5f90028` — forward-port to live main via the API route before opening PRs (pattern:
`~/workspace/tagger-prs/recon-2026-12-08/wt-native-push.py` / `push_r1.py`; blob/tree/commit/ref
with JSON payload files via `--input`; verify nested blobs with `?recursive=1`). Never
`git -C <worktree>` discovery; cd into the worktree and run plain git there. Never use
`rebase_branch.py` (runs `git -C` discovery internally).

### §3.1 — Tests R9 / R12 / R13 (no work done, no PR; spec in ledger §2)

- **R9 — T3-M5: abort-latency + PCM-MD5 invariance tests.** Add tests proving a cancelled
  FFmpeg job aborts promptly (bounded latency) and that an aborted-then-retried transcode
  produces byte-identical PCM (MD5) to an uninterrupted run. Acceptance: new tests fail on
  pre-fix code, pass on fixed code; full suite green in CI.
- **R12 — T2-m5 (widget limb): widget coverage for `_restoreAll()`.** Widget tests driving the
  restore-all path (Settings restore action) end to end. Acceptance: coverage of the
  `_restoreAll()` limb; suite green in CI.
- **R13 — T4Q-m3 (test limb): drive `AppLifecycleState.detached` in the process-death test.**
  Extend the process-death test to actually drive the `detached` branch (currently never
  driven). Acceptance: the `detached` limb is covered; suite green in CI.

### §3.2 — Build-config R14 / R16 (spec-ready; R15 is separate, see §4)

- **R14 — TG-2: NDK hardening + 16 KB page-size flag in `android/app/src/main/cpp/CMakeLists.txt`
  (28 lines, currently zero hardening flags).** Add, target-scoped:
  `target_compile_options(sovereign_whistle PRIVATE -fstack-protector-strong -D_FORTIFY_SOURCE=2)`
  (non-Debug for `_FORTIFY_SOURCE=2`) and
  `target_link_options(sovereign_whistle PRIVATE -Wl,-z,relro -Wl,-z,now -Wl,-z,max-page-size=16384)`;
  `-mbranch-protection=standard` on arm64-v8a, `-fcf-protection=full` on x86_64 (split because
  `-fcf-protection` is x86-only). Acceptance: (1) flags present for every ABI branch;
  (2) CI Android build green on the PR head (the readelf gate itself is workflow-scope — Glenn
  applies, do not attempt it); (3) no other native file touched. Must NOT touch
  `.github/workflows/*`, `libneedle.a`, any Dart code.
- **R16 — TG-1 (residual limb): pin the EmbeddingGemma HF revision in
  `lib/core/embedding_model.dart` (apply to LIVE main, not the stale `5f90028` worktree copy).**
  VERIFIED live 8 Dec 2026: Hugging Face `litert-community/embeddinggemma-300m` live main
  revision `459f1d37fec9635eb1730ebdbc219bfc3226c8e7` (README via `resolve/main/` vs
  `resolve/459f1d37…/` byte-identical, SHA-256 `d48edd46…`); ModelScope mirror revision
  `2464ff2a14502bc72c81bedac89f7eae9d314c5d` (SHA-256s match existing pinned constants).
  Edit: `resolve/main/` → `resolve/459f1d37fec9635eb1730ebdbc219bfc3226c8e7/` in 3 HF URLs;
  `resolve/master/` → `resolve/2464ff2a14502bc72c81bedac89f7eae9d314c5d/` in 2 ModelScope URLs;
  `Revision=master` → `Revision=2464ff2a14502bc72c81bedac89f7eae9d314c5d` in 2 ModelScope API URLs;
  SHA-256 constants UNCHANGED. Re-verify the revisions live at build time (do not trust this
  file blindly — upstream may have moved). Acceptance: (1) pinned SHA verified live against HF
  at build time and recorded in the PR body; (2) existing `gguf_integrity_test.dart` / embedding
  tests green; (3) expected SHA-256 constants unchanged. Must NOT touch the SHA-256 verification
  logic (#176) or the mirror fallback order.

## §4 — R15 / TG-9: ACRCloud Gradle flavor (NOT buildable as specified — workflow-gated)

**Do NOT build `productFlavors` as specified without Glenn's workflow update first.** Adding
flavors breaks CI: the unflavored tasks `flutter build apk --debug`, `testDebugUnitTest`,
`assembleRelease` (all run in `.github/workflows/android-native.yml`, workflow-scope,
untouchable from the VM) would fail with "task not found", and the APK filename becomes
`app-proprietary-debug.apk`, breaking the workflow's hardcoded `app-debug.apk` path.
**What Glenn must decide/apply first:** (1) workflow update — flavor-qualified commands +
APK path; (2) the ACRCloud evaluation-license redistribution-terms check — record the terms
verbatim if public and permissive; if they restrict redistribution, STOP and record it as
Glenn's call, do not guess the license.
**Once unblocked, the build:** add `productFlavors` (with a `flavorDimensions`) to the Android
build so the ACRCloud bridge (proprietary `.jar` + 4-ABI `.so`) can be excluded from a pure
F-Droid main build, matching what `LICENSES.md` §3 already claims is possible. Files:
`android/app/build.gradle` (+ `build.gradle.kts` if that is where flavors live — verify first);
`LICENSES.md` §3 only for the terms note. Acceptance: (1) flavor builds in CI (or a documented
local-build verification if CI can't build flavors); (2) default flavor byte-identical behaviour
(existing tests green); (3) `AcrCloudBridge.kt` / `MetadataSources.acrConfigured()` graceful
fallback still works when keys are absent. Must NOT touch the ACRCloud integration code itself
or the committed proprietary binaries (do not delete them in this PR).

## §5 — M7 workflow patch + SEC4-E bundle (Glenn applies via browser/laptop)

**Why the VM can't:** token lacks `workflow` scope — `.github/workflows/*` cannot be pushed
from this VM. Patch: `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` (636 bytes;
`git apply --check` was clean vs `de0942a` — RE-CHECK vs new main). Other copy: local branch
`fix/ci-and-doc-nits` (`e6f2125`, do not delete).
**What M7 is:** both workflows still have `pull_request: branches: [main]` (`dart.yml:7-8`,
`android-native.yml:6-7`); PRs whose base is not `main` get zero CI. Remove the restriction
(`push: branches: [main]` + path filters intact).
**Bundle with it (PR-SEC4-E, plan `~/workspace/tagger-prs/audit4/pr-bodies/pr-sec4-e-ci-gates.md`):**
`concurrency` + `timeout-minutes: 30` on `dart.yml`; `paths:` filters on `dart.yml`; re-pin all 6
`uses:` to 40-char SHAs (resolve live at apply time — C4 SHA-vs-tag is Glenn's decision; if SHAs
are adopted, add Dependabot; do NOT adopt SHAs without it); Pack 9 Python manifest guard
(portable, no awk) + gitleaks step; readelf 16 KB gate parsing EVERY `PT_LOAD` `p_align` on the
debug APK's `.so` files (assert `0x4000` or multiple). **Acceptance:** CI green on a non-main-base
PR (the M7 proof); readelf gate fails on a deliberately misaligned fixture `.so`; docs-only
pushes skip builds. **Note:** Play blocks API 35+ updates from **1 Feb 2027** — re-check Play
Console before release (Google has moved this date before). Floors are fine: AGP 9.1.1, KGP
2.4.20, compileSdk 36. This also unblocks the N4 / N5 / T4-16KB / C1–C8 workflow-gated items
in the ledger §3 table.

## §6 — License-gate workflow (N6; PR #149 OSS5-A is PARTIAL, not FIXED)

The license-gate workflow file never landed. Policy + checker + waivers exist; the gate has
never run — no SBOM, no Trivy run, no artifact. **Glenn applies**
`.github/workflows/license-sbom-gate.yml` (draft in the PR-OSS5-A body; resolved SHAs D11 — see
§10). When applied, pass `--sbom sbom.cdx.json` to the checker for the strict stale-waiver check
(the plan draft omits it). T7R4 is dormant until the gate lands (its `load_waivers`
non-empty-justification + reviewer rule, merged as #170, only bites once the gate runs).
Acceptance: the gate runs on a PR, fails on a deliberately unlicensed dependency, passes on
main. Do NOT merge anything on the gate's behalf — report its first run result to Glenn.

## §7 — PR-M (spider.py / updater.py) — BLOCKED, do not touch from the VM

Standing block: the `spider.py` / `updater.py` execution-risk flag (T1n fix, PR-M). From the
laptop clone (no flag there), verify whether the T1n fix still applies at the new head, answer
the PR #99 `ERROR: Bad state:` prefix question from the code, and build PR-M if the fix holds.
If the flag concept applies on the laptop runtime too, leave it for Glenn and record exactly
what tripped. Do NOT open `spider.py` or `updater.py` from the VM at all — not even to read them.
(Ref: local-model spec §6.)

## §8 — Device verification checklist (Moto G 2025, serial `ZT4222BMWN`)

Run on the Moto G (Dimensity 6300, 2 performance cores — `n_threads = 2` for any on-device model
work). Record every run in the QA-M15 log, decided shape `docs/qa/runs/<date>_<sha>.json`
(QA D15: status `pass | fail | flaky | quarantined`) — do NOT assert device results from the VM.
Blu View 5 is the second device if QA-D14 says so. (Ref: local-model spec §9.)

1. **Rotation acceptance (PR-T4Q1):** rotate on workbench (loaded queue), library, photos grid,
   orb overlay; no state reset, no duplicated audio callbacks (no double error toasts, no double
   queue reload); kill from recents and relaunch restores playlist + chains.
2. **Cold start + peak RSS — first measured row (PR-T4Q3):** cold start to interactive UI + peak
   RSS for the current head; this row replaces the unbacked README §8 "Measured Baseline" numbers
   (QA-D13: qualify or strike).
3. **Flat Curve guard smoke (PR #100, host gate):** the merged workbench guard + dead-code removal
   — verify the guard fires and the curve behaves on device.
4. **Restore hardening (PR-T2A/T2B/T2C):** backup → corrupt one store in the archive → restore →
   prior state intact; 1-byte-flipped re-encrypted store → clean refusal, live data untouched;
   nearly-full disk → clean refusal, no partial file; interrupted 141 MB Whisper download resumes
   instead of restarting.
5. **Thumbnails (PR-T3A):** Photos grid on an EXIF-rotated set — orientation correct; rotate a
   file's EXIF, re-tag, art refreshes; grid scroll cancels in-flight decodes. **Also the EXIF
   thumbnail set for REA #190 (Aves):** the Aves copy (EXIF orientation on grid thumbnails) has a
   Moto G device gate with EXIF 6/8 photos REQUIRED before merge — double-correction unknown.
6. **Tag writes (PR-T3B):** batch-edit 3 owned tracks — exactly ONE OS consent dialog for the
   whole batch; transcribe — `.lrc`/`.srt` sidecar exists, timestamps match the audio.
7. **Whisper (PR-T3C/T6B):** transcribe 10 s of silence — no model call, no hallucinated output;
   start a transcription, cancel by `job_id`, job stops and the queue proceeds; clip/mute/mux an
   mp4 — faststart confirmed via the forensics inspector. (Now also covers #192's `+faststart` and
   #195's VAD gate — verify the VAD gate suppresses the model call on silence.)
8. **WebView (PR-SEC4-A):** Genius page → close → reopen — no persisted session; 302 to an
   off-allowlist host is blocked; overlay app cannot tap through on the backup-passphrase screen.
9. **Boot sweep (PR-SEC4-B):** force a migration failure (vault unavailable at boot) — Doctor
   shows it. (Now also covers #194's boot hook: kill the app mid-journal-write, relaunch, the
   retained journal is recovered via the Settings action path.)
10. **Frame profile (PR-T4A/T4B):** Moto G frame profile on the wave view; amp-meter tick repaints
    only the wave region; animated-blur cost measured before/after. (T4-blur numbers limb — the
    harness was built as #163; the Moto G before/after numbers are still owed.)
11. **Whisper capture (PR-T3C):** `VOICE_RECOGNITION` source confirmed on device (no OEM AGC
    distortion in captured speech). (Now also covers #185's `MIC` → `VOICE_RECOGNITION` change —
    voice-sample before/after; and the 4000px fixture write→read-back for the cover-art cap.)
12. **T7-R2 device check:** ReplayGain call-site check (#168) — verify on device that only
    `ok == true` reports "TAGS WRITTEN ✓".
13. **TG-5 / T4Q-M2 first measured run:** needs a real Moto G run + committed
    `docs/qa/runs/<date>_<sha>.json` (D15 shape). Also the first measured run for T4Q-M2.
14. **P6 thread-count:** on-device thread-count measurement for the GGUF loader path (spec §9
    carry-over; no VM measurement exists).
15. **Splash cold start:** Moto G cold-start check for #183 — Android 12+ icon masking may crop
    the "S" corners on API 31+; fix is a padded icon asset (Glenn's call, not code).
16. **Host gate + smoke:** Android Gradle host gate on the laptop (skill
    `~/workspace/custom-skills/android_gradle_host_gate/SKILL.md`) + the dual-device ADB smoke
    (skill `~/workspace/custom-skills/dual-device-adb-smoke/SKILL.md`) — the VM has no Java/Android
    SDK, so the Gradle host gate is laptop/CI only.

## §9 — End-of-run state refresh (REPO_STATE + memory.md; do LAST, against the FINAL head)

`REPO_STATE.md` on main goes stale with every merge after #177 (`ab05c2c`). At handoff time main
is `cf43e4b` — five merges past it (#184, #185, #187, #189, #194) plus the §2 PRs' outcomes.
**Procedure (local-model spec §13):** re-verify live state (`gh pr list --state open`,
`gh api repos/GhostMan612/sovereign_tagger/commits/main --jq '.sha'`, audit reports on disk),
then a small docs-only follow-up PR (same merge bar: CI `build` green on head +
MERGEABLE/CLEAN, mark ready first, squash-merge, prune after confirmed merge): rewrite the
Head section + Open PRs table + Audit state + Open decisions in `docs/REPO_STATE.md` to the
final verified state, and refresh root `memory.md` (4-file foundation) the same way — its
§187 refresh covers main `ea6db5c` and is already stale past #189/#194. Record only verified
live state — do not guess counts or heads. If the §2 PRs are still open at handoff time, the
refresh must list them as open with their exact reason; if they merged, list their squash SHAs.
**Current verified facts for the refresh (as of §0 snapshot):** main `cf43e4b`; merged this run
#184 `d81e18a`, #185 `ea6db5c`, #187 `332baa5`, #189 `58e0e62`, #194 `cf43e4b`; open: #186
(`996e6c8`), #192 (`fc74b11`), #195 (`7ff373a`), #188, #190 (see §12); 20 handbooks on
main (18 sweep + Kotlin #191 + Python & API #193); ledger verdict NOT RECONCILED (32 fixed / 9 partial / 14 VM-doable built / 21 blocked).

## §10 — Open decisions for Glenn (NEVER decided by an audit, a build, or this handoff)

Full table from local-model spec §11 (verbatim — decide none):

| ID | Question | Context |
|---|---|---|
| D-T2-1 | D2D posture: exclude-everything vs document the split (plaintext index files transfer, prefs do not) | §8.1 T2B |
| D-T2-2 | KDF: PBKDF2-600k floor or Argon2id (Bouncy Castle vs libsodium JNI + Moto G 64 MiB measurement)? | §8.1 T2C |
| D-T2-3 | Media bundling in backups (vs labelling "indexes only")? | §8.1 T2C |
| D-T2-4 | Free-space rule for backup/restore (which number)? | §8.1 T2C |
| D-T2-5 | Staging scope: full Pack 5 7-step protocol vs prefs-snapshot minimum? | §8.1 T2A |
| D-T2-6 | Golden fixtures: commit real encrypted archives (synthetic data only)? | §8.1 T2D |
| D1 / D2 | Build the ThumbnailRepository? Migrate legacy ExifInterface → AndroidX 1.4.2? | §8.2 T3A — TOP pending item once decided; T3-MAJ1 is the single remaining Stream B major |
| D3 | Extend the existing `createWriteRequest` grant flow to batch tag edits? | §8.2 T3B |
| D5 / D7 | Disk-space rule 2x vs 1.5x? Q5_1 swap (device verification first)? | §8.2 T3C — D5 gates the #195 disk-check limb (not built) |
| D4 | Whisper migration: FFmpegKit filter → whisper.cpp JNI, or stay? | T3C note — Audio D1 |
| D11-a/b | Adopt the resolved SHAs? Checkout v7.0.1 instead of v4.2.2? | §8.1 OSS5-A (license gate) |
| D12-a/b/c/d | Checker vs Rego? Gate trigger `[pull_request, push]` vs PR-only? Mutagen waive-or-pin? Pack 10 annotation wording? | §8.1 OSS5-A/B |
| D3 (OSS) | Confirm the C3 correction (keep `severity:`)? | §8.1 OSS5-A |
| D10 | SBOM-per-release order? | §8.1 OSS5-A |
| QA-D12/D13/D14/D16 | Device serials in the repo? README §8 numbers qualify-or-strike? Rotation-acceptance device scope? Build order T4Q1 → T4Q2 → T4Q3? | §8.1 T4Q1–Q3 |
| N1 | pCloud PKCE/App Link flow change (+ pCloud console redirect-URI update)? | §8.3 SEC4-C — plan PR-SEC4-C; do NOT build without the call |
| N2 | Class 3 biometric gate on vault unlock at all? | §8.3 SEC4-D — plan PR-SEC4-D; do NOT build without the call |
| C4 | SHA-vs-tag for CI pins (if SHAs adopted, add Dependabot)? | §5 / SEC4-E |
| PR-N | Drift vault vs smaller JSON path? | Standing (T4C records shapes only) |
| PR-L | Migration window (standing)? | Standing |
| Flutter D1 | Which Flutter apps, if any, to monetize (gates C9)? | §10 |
| Play D2/D3 | Signing route? `release.yml` adoption order? | §10 — see §11 below |
| Misc | Mutagen keep-or-drop? S15 `FLAG_SECURE` scope? C9 release practice? Audio D1 Whisper migration? Sensors D3 B2 path? Dart/Flutter D1–D6 (go_router/Riverpod, Drift=PR-N, HeavyOpGuard, Pigeon, native splash, secure storage)? Git/CI-CD D1–D7? Local AI D6 (Template 1 engine work order), D10 (llama-bench run, unrun)? Offline Doc D7 (native-layer export atomicity audit)? Slice-5 allowlist classes A1–A7 (none approved, all default OFF)? Hands-free D2/D3? | Standing decision queue — see audit reports §9 / repo notes |
| **DECIDED** | **QA D15** — one JSON file per run at `docs/qa/runs/<date>_<sha>.json`, status `pass \| fail \| flaky \| quarantined`, v1.2 fields verbatim (Glenn, closeout doc PR #147, 6 Dec 2026). | §8.1 T4Q3 |

## §11 — Host gate + signing / release (laptop)

- **Android Gradle host gate:** use the `android_gradle_host_gate` skill
  (`~/workspace/custom-skills/android_gradle_host_gate/SKILL.md`) — it records the laptop's
  environment, dependency, and test failures so they are not re-diagnosed. No Java/Android SDK
  exists on the VM; the Gradle host gate is laptop/CI only.
- **Signing (Play Billing D2 — OPEN, Glenn's call):** no keystore exists anywhere. Options:
  upload key + CI secret vs Azure Trusted Signing (~$10/mo) vs SignPath (free for OSS). Tagger
  release signing is env-gated on `SOVEREIGN_KEYSTORE` and falls back to null; `versionCode`
  defaults to `"1"` (`build.gradle:22`). A release APK is NOT Play-ready as-is.
- **Release practice (D3, C9):** `release.yml` adoption order is Glenn's call; no `release.yml`
  in any repo's own workflows; no `bundleRelease` in any CI; no bundle in CI. **16 KB deadline
  1 Feb 2027 — re-check Play Console before release** (Google has moved this date before).
- **Flutter toolchain on the laptop:** `flutter analyze` + `flutter test` for every code PR;
  `flutter analyze` currently runs `--no-fatal-infos` (info-level lints can't fail CI —
  PR-T4C records the keep-or-drop call).
- **VM toolchain (for reference):** Flutter 3.47.7 at `~/workspace/flutter-sdk/flutter/bin/flutter`;
  flutter tests need `TMPDIR` under `~/workspace/...` + `--concurrency=1`; `/tmp` is wiped
  mid-task and nearly full — keep working files under `~/workspace/`, never `/tmp`.

## §12 — Open PRs NOT owned by this run (do NOT touch)

- **#188** `rea/llamadart` (GGUF fd-load + GPU-memory-fit, head `4b35d93`; Dart build failure at
  last check). **#190** `rea/aves` (EXIF orientation to grid thumbnails, head `25ddd56`; Dart
  build success — Moto G device gate with EXIF 6/8 photos REQUIRED before merge, §8 item 5).
  Both are REA auto-copy PRs from the 8 Dec 2026 REA pass (Glenn approved ~02:05 CST); work
  files `~/workspace/rea-copy-2026-12-08/`.
- **#193** `docs/handbooks-python-api` — MERGED by another agent (squash `5f40b69c`, 09:18 UTC).
  Closed; do not touch its history. (Was listed open in earlier drafts of this handoff — corrected
  04:0x CST after live verification.)

## §13 — What NOT to do

- Do not re-audit closed items (SEC1/SEC2 CLOSED — zero live-code hits for `0x53` /
  `LEGACY_PHASE38_SECRET`; only the rejection-test fixture). Do not re-file "B2 fixed by PR
  #103" (imprecise) or "createWriteRequest zero hits" (wrong — `MainActivity.kt:716`) or
  "Trivy license findings carry no severity" (overturned — keep `severity:`).
- Do not build PR-SEC4-F (superseded), SEC4-C/SEC4-D (Glenn's call first), or workflow files
  from a token without workflow scope.
- Do not touch `spider.py` / `updater.py` from the VM (§7); do not merge on "no run yet" or
  UNKNOWN/conflicted; do not parallelize merges or builds on the same files (T3B after T3A;
  T3C/T6B after T3B; T4Q2 after T4Q1; T2B after T2A; T2D last; W2-16 last).
- Do not claim Dart/analyze/device verification from the VM — every device claim needs a Moto G
  run recorded in the QA-M15 log (D15 shape).
- Open questions carried (not code findings — answer from Glenn, don't guess): grabber tab
  COOKIES INSTALLED or not; Hunter 7 design decisions; PR #99 `ERROR: Bad state:` prefix; #92
  Q1/Q2/Q3; #93 threshold/cap + cold-index gating; #94 play-recording/Forge-follow-up/
  offer-surface; #131 `deprecated_member_use` at `whisper_download_test.dart:11` follow-up.
- W2-11 (Q2) and W2-16 (Q10) are DONE (merged #151 / #159, Stream E) — do NOT rebuild them.
- Do not decide Glenn's open decisions inside PR bodies or reports; spec options and leave the
  call to him. Decompiled proprietary code is understanding-only: never commit or paste it; only
  behavioral specs cross from a clean room. Poweramp clean room:
  `~/workspace/rea-cleanrooms/sovereign-tagger/poweramp/`, trial APK SHA-256
  `37bc6a0d996c13eb7671f125e0d90141a41ef7021fff98e659960ac46c454c2f`.

## §14 — Verification commands (laptop / VM)

```sh
# Live state (always re-verify before acting — main moves)
gh api repos/GhostMan612/sovereign_tagger/commits/main --jq '.sha'
gh pr list --state open --repo GhostMan612/sovereign_tagger
gh api repos/GhostMan612/sovereign_tagger/pulls/<n> --jq '{mergeable, mergeable_state, draft, head: .head.sha}'
gh api repos/GhostMan612/sovereign_tagger/commits/<sha>/check-runs?per_page=50 --jq '.check_runs[] | .name + " | " + .status + " | " + (.conclusion // "-")'
gh run view <run-id> --log   # failing test name when a PR goes red

# Flutter (VM: Flutter 3.47.7; laptop: local toolchain)
export TMPDIR=~/workspace/<workdir>/tmp-flutter
~/workspace/flutter-sdk/flutter/bin/flutter analyze --no-pub --no-fatal-infos
~/workspace/flutter-sdk/flutter/bin/flutter test --concurrency=1 <test-file>
python3 -m unittest discover -s test/python -p 'test_*.py'   # after any Python touch (116 tests last run)

# Merge (only when CI green on head + MERGEABLE/CLEAN; REST merge endpoint 404s on this token)
gh pr ready <n> --repo GhostMan612/sovereign_tagger
gh pr merge <n> --squash --repo GhostMan612/sovereign_tagger
# then verify the merge commit on main, THEN prune the branch as a separate step:
gh api repos/GhostMan612/sovereign_tagger/git/refs/heads/<branch> -X DELETE
```

---
*Sources: local-model spec `~/workspace/your_files/sovereign-tagger-local-model-workorders-2026-12-06.md`
§0/§5/§6/§7/§9/§10/§11/§12/§13; recon ledger `~/workspace/tagger-prs/recon-2026-12-08/ledger.md`
§2 (R9/R12/R13/R14/R15/R16) + §3 (blocked table) + §4 (counts) + §5 (limits); fix-worker handoffs
for #186 (`996e6c8`), #192 (`fc74b11`), #195 (`7ff373a`); live `gh api` checks 8 Dec 2026 ~03:56 CST.
Work dir: `~/workspace/tagger-prs/recon-2026-12-08/` (ledger, evidence/, worktrees, fix logs).*
