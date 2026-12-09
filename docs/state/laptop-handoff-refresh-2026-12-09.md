# Sovereign Tagger — Laptop Handoff REFRESH (9 Dec 2026)

**Delta document, not a rewrite.** Base: `~/workspace/your_files/sovereign-tagger-laptop-handoff-2026-12-08.md` (399 lines; on main at `docs/state/laptop-handoff-2026-12-08.md`). Everything in the base that is not contradicted below still stands — in particular §3 (flag-blocked work), §4 (R15/TG-9 ACRCloud flavor, workflow-gated), §5 (M7 workflow patch + SEC4-E, Glenn applies), §6 (license-gate workflow; #149 OSS5-A still PARTIAL), §7 (PR-M blocked: do not touch `spider.py` / `updater.py`), §8 (Moto G device checklist), §10 (open decisions for Glenn), §11 (host gate + signing/release), and §14 (verification commands). This refresh covers only what changed 8–9 Dec 2026, verified live 9 Dec ~07:20–07:30 CST.

**Status snapshot (verified live 9 Dec 2026 ~07:20 CST; re-verify before acting):**
- Main: `4e37bea6` ("feat(grabber): wire #204 download task queue into the grabber tab (#210)"). Main moved `e48374be` (8 Dec 14:41) → `4e37bea6` through merges #201–#210 (see below).
- Open PRs: **2** — #190 (Aves EXIF, draft, device-gated) and #211 (docstring fix, draft, CI pending at time of writing).
- 4-file foundation, artifact chain, and living-repo placements from 8 Dec are all on main and unchanged by this round.

## §R1 — What the VM finished 8 Dec afternoon → 9 Dec morning (do NOT redo)

**REA auto-copy + auto-distill, rounds 1–2 (Glenn's fleet order 8 Dec ~17:11 CST; revised ~19:13 CST: docs work too, code focus). COMPLETE.**
- Round-1 coordinator died on a runtime compaction error after substantial work; round 2 resumed from its log and finished. Work dir: `~/workspace/tagger-prs/rea-distill-2026-12-08/` (COORDINATOR_LOG.md).
- Merges (all green+clean, all branches pruned, all contents verified on main):
  - #201 `2c66d3e` — chore(ytdlp): bump bundled yt-dlp to 2026.12.6; fix lockfile drift and Windows path handling. (Not the coordinator's work; landed between 14:41 and 17:26 CST.)
  - #202 `5368f2e` — REA distill: Seal follow-ups in bridge.py (format sorters, download-archive dedup, SponsorBlock graceful degradation).
  - #203 `8327ad3` — Forge: compare YEAR through TagModel 2-digit-year rule (Poweramp wire-in).
  - #204 `7a252e7` — REA distill: download task state machine + persistent queue model.
  - #205 `25b4ee93` — REA copy: native_exif EXIF read/write bridge (Dart + Kotlin). Was red on the Android jobs; fixed with Robolectric 4.16 + a Pillow-regenerated fixture, no tests weakened.
  - #206 `d500d24f` — Seedvault distill: parameterized backup retention + backup-set registry.
  - #207 `b3eaa3d8` — Seedvault distill: backup backend abstraction + local backend + retry decorator.
  - #208 `585d7091` — Seedvault distill: HKDF labelled subkeys + BIP39 12-word recovery code.
  - #209 `e7bdb523` — distill specs docs: 10 files under `docs/rea/specs/` + index, behavior only, no candidate code pasted.
  - #210 `4e37bea6` — wire the #204 download-task model into the grabber tab (UNFINISHED DOWNLOADS section with RETRY/DISMISS, restore-on-startup).
- Copy half CLOSED: inventory found only native_exif (placed, merged) and flutter_exif_rotation (HELD until #190 lands — reconcile with #190 rather than duplicate).
- Distill verdicts with no PR: llamadart loader — Tagger has NO GGUF load path to wire into (actual loader is LiteRT .tflite; #188 surface is contract-only by design). Real loader needs Glenn's D-T1 (which GGUF model, if any) + laptop native runtime + Moto G proof. Spec: `~/workspace/tagger-prs/rea-distill-2026-12-08/llamadart-loader/llamadart-loader-wiring-spec-2026-12-08.md`.
- TagSplitter NOT wireable (no production split site; Library multi-artist grouping is Glenn's call — specced in the worker DECISION.md and in `docs/rea/specs/spec-tagsplitter-decision.md`).

**Reconciliation round 2 (9 Dec ~07:20 CST; this run). Work dir: `~/workspace/tagger-prs/recon-round2-2026-12-09/`.**
- Fresh Codex Brain re-check: verdict **NEEDS-UPDATE, NEED-NEW none**. Report (workspace only, NOT placed in the repo): `~/workspace/tagger-prs/recon-round2-2026-12-09/recheck-report-2026-12-09.md`. Drive now 85 items = 84 sets + 1 zip (up from 67 at 14:28 on 8 Dec). All 13 new domains assessed — none belongs on Tagger (SAF non-fit verified: 0 `DocumentFile` / `ACTION_OPEN_DOCUMENT_TREE` code hits). 20 placed PDFs byte-identical to 14:28. Updates available on Drive: Android Graphics v1.1 (API 36 + 16 KB — closes the API-36 stale label), Android Gradle v1.2 (API 35/36 deadlines, NDK r28, R8 full mode), MCP Servers v1.1 (SDK v2, 11450 bridges). Still held: Local AI + Testing/QA need Drive rebuilds (none exists); Media/FFmpeg needs Glenn's D2 true-peak pin. Placement of the re-check report or any handbook update needs Glenn's separate go-ahead.
- GGUF canonical check: **PASS, no violation.** The only code file (`lib/core/gguf_integrity.dart:34-35`) states the canonical capital-D path (`/storage/emulated/0/Documents/.Sovereign_GGUFs`). Zero case-sensitive lowercase `documents/.Sovereign_GGUFs` hits in code and in 12 of 13 docs; the single lowercase occurrence is in the historical scan report `docs/state/living-repo-self-aware-scan-2026-12-08.md` as verbatim quotes of Glenn's pasted order, explicitly flagged there as not-to-be-adopted. Glenn's pasted lowercase variant must NOT be adopted.
- #211 (docstring fix, see §R2) opened this round; CI pending at time of writing.

## §R2 — Open PRs at refresh (merge when green+clean; never merge #190 on CI alone)

- **#190 — feat(photos): apply EXIF orientation to grid thumbnails (Aves port, B2). Draft. Head `c6711ad`. CI 3/3 green on the head (run 48201252023). Mergeable clean (re-verified 9 Dec ~07:24 CST). Rebase onto main `7a252e72` verified content-identical (one dropped blank line only). DO NOT MERGE — the Moto G EXIF 6/8 device gate still stands. Merge only after the device check passes.**
- **#211 — docs(download_task): correct stale 'not wired into the grabber tab' header (wired since #210). MERGED as `f6e11b6e` (squash), 9 Dec ~07:40 CST; branch auto-deleted on merge (ref 404).** Docstring-only fix (header paragraph, lines 15–21): the model IS wired into the grabber tab since #210; the foreground-service lifetime rule is still a follow-up (no service exists yet). Diff vs main `4e37bea6`: only that paragraph changed. **CI note:** the first build run failed (1098 passed, 1 failed) on `test/tab_grabber_download_tasks_test.dart: "canceled download drops the task from the queue"` — NOT caused by this change (docstring-only). Main's own push run on `4e37bea6` (48214177430) failed the same way on a *different* test in the same file ("retry starts a fresh download for the restored task"), so the file is flaky on main. One re-run of the failed job went green (build 3m25s, Android jobs unchanged pass); merged green+clean per the standing rule. The flaky test file is a leftover for the laptop crew (see §R3).

## §R3 — Device / decision gates still owed (additions since the 8 Dec handoff)

- **Flaky test file `test/tab_grabber_download_tasks_test.dart` (new finding this round):** failed 1 test in main's own push run on `4e37bea6` (run 48214177430: "retry starts a fresh download for the restored task") and 1 *different* test in #211's first build run ("canceled download drops the task from the queue"); #210's PR runs passed, and #211's re-run passed. Signature of a timing/order-dependent flake in the #210 wiring's tests (flushUntil/drainTimers). Needs a proper look at the cancel/retry async paths — do not just re-run CI forever.
- **#190 Moto G EXIF 6/8 check** — unchanged, still the only gate on #190. If double-correction is confirmed, a fix is needed before merge.
- **#204 follow-ups (device):** foreground-service lifetime rule not wired (no service exists yet); device run owed — real yt-dlp bridge + kill-app-mid-download restore on the Moto G (untested).
- **flutter_exif_rotation** — held until #190 lands; reconcile with #190 rather than duplicate.
- **llamadart loader** — no PR; gated on Glenn's D-T1 (which GGUF model, if any) + laptop native runtime + Moto G proof.
- **Spec gates (all in `docs/rea/specs/`):** Beets calibration needs a Moto G ground-truth corpus; template engine blocked on Glenn's D1–D4; Kid3 needs the device gate + D1; whisper decoding knobs gated on Audio D1 + Moto G measurements; Seal cookie harvest is device-gated.
- **Masterbook updates available (Glenn's placement call):** Graphics v1.1, Gradle v1.2, MCP v1.1 (see the re-check report). Local AI + Testing/QA still need Drive rebuilds; Media/FFmpeg still needs the D2 pin.
- **QA attestation:** `docs/qa/runs/` still holds only the example template — no real QA run JSON attests current main. TG-5 remains open.

## §R4 — What NOT to do (additions)

- Do not merge #190 on CI-green alone — the device gate is the merge condition.
- Do not adopt the lowercase `documents/.Sovereign_GGUFs` path from Glenn's pasted order text (it appears verbatim in the scan report as a quote; the canonical path is capital-D `Documents`).
- Do not re-run the 8 Dec auto-copy/distill program or the 8 Dec reconciliation — both are complete; this refresh is the delta.
- Do not place the 9 Dec Brain re-check report or the handbook updates in the repo without Glenn's separate go-ahead (report-only round).
- PR-M (`spider.py` / `updater.py`), workflow files, and the M7 patch remain as in the base handoff (§5, §7).

## §R5 — Verification commands (refresh deltas)

```
# Live state (always re-verify before acting — main moves)
gh api repos/GhostMan612/sovereign_tagger/commits/main --jq '.sha'
gh api "repos/GhostMan612/sovereign_tagger/pulls?state=open&per_page=100" --jq '.[] | "#\(.number) \(.title) head=\(.head.sha)"'
gh pr checks 190 --repo GhostMan612/sovereign_tagger
gh pr checks 211 --repo GhostMan612/sovereign_tagger
# Merge (only when CI green on head + MERGEABLE/CLEAN; REST merge endpoint 404s on this token)
gh pr ready <n> --repo GhostMan612/sovereign_tagger
gh pr merge <n> --squash --repo GhostMan612/sovereign_tagger
# then verify the merge commit on main, THEN prune the branch as a separate step
```
