<!-- Genesis: new file, 8 Dec 2026 — Sovereign Tagger repo-root cognitive file, 4-file protocol. Adapted from Vision-Engine's template (PR #47, head ccd0ada); content is Tagger-specific, not copied. -->
# memory.md — Sovereign Tagger

**What this file is.** Sovereign Tagger's repo-root cognitive file under
the 4-file Cognitive Root Protocol. A compact snapshot of verified state:
main SHA, merged waves, open audit items, hardware quirks, post-mortems.
Updated post-merge or on a milestone — not on every PR. Distinct from
the Codex Brain skill and from the Drive/SQLite Codex store.

**Snapshot date:** 8 Dec 2026. Main verified live ~01:50 CST.

**For changing state, read `docs/state/README.md`** — but note it is
NOT on main yet: it lives only in **draft PR #177** (head `b60ad72`,
open, draft), pending merge. Until #177 lands, the live-state record
is that draft plus the VM-side work record below. Open-PR states, CI
results, and the decision list go stale within hours; they live there,
not here. This file carries only the slow-moving facts.

**VM-side work record (workspace-local, not in-repo):**
`~/workspace/your_files/sovereign-tagger-local-model-workorders-2026-12-06.md`
— §0 is the finished-work ledger, §8 the build queue, §11 the open
decisions. Label it as workspace-local whenever cited; it is not a
repo path.

## Verified main

- Main: `e81b487` — "docs(handbooks): update CV / OCR / Drone 10-Pack
  Masterbook to v1.1 Patched (#143)", merged 8 Dec 2026. The handbook
  landing run is in progress (16 handbook PRs landed; #145/#146 still
  open, ready for review).
- Open PRs: **4 total** — #145, #146 (handbook, ready), #147 (draft,
  knowledge-base closeout + repo-state snapshot, landing coordinator
  owns it), #177 (draft, state handoff). Zero open code PRs.
- Handbooks: 16 on main (`docs/handbooks/`, 15 PDFs + `README.md`).

## Merged waves (verified)

- **Stream A (backup, audit #5):** #150, #157, #160, #161 merged.
  PBKDF2 250k→600k, timestamped `.sov2` exports, free-space preflight
  2× backup / 2.2× restore staging, unknown-version refusal.
- **Stream C (OSS + QA + docs, audit #5):** #149, #152, #153, #154,
  #155, #158 merged. OSS5-A is PARTIAL — license-gate workflow never
  landed (Glenn applies); T4Q3 landed the D15-decided QA-run shape.
- **Stream E (audit #3 leftovers):** #151 (W2-11), #159 (W2-16) merged.
  Audit #3 leftovers CLOSED except workflow-gated C1–C4.
- **T7R fixes (audit #7 regressions):** #167–#170 merged, all four.
- **REA pass-2 auto-copy wave 1:** #171–#176 merged (main `921aab34`).
  **Wave 2:** #178–#182 merged (main `ecf45085`). 11 copies total.
- **Splash screen:** #183 merged (main `0138e6c`). Layers 1+2 landed;
  Layer 3 pre-existing, unmodified. No invented logo; no red-light
  mode. Device gate owed: Moto G cold-start check (API 31+ icon
  masking may crop the "S" corners — padded icon asset is Glenn's
  call).

## Open audit items (all verdicts NOT RECONCILED)

- **Audits #1–#5 and #7 NOT RECONCILED.** Audit #6: delta 0 new.
  Audit #7 re-verified 6 Dec 2026 — NOT RECONCILED.
- **Audit #4:** 4/7 majors FIXED (T4-M1, T4-M2, T4-M3, T6-M1), 3 STILL
  OPEN (T3-MAJ1, T6-M2, T6-M3 — Stream B, 0 built); minors 12 FIXED /
  2 PARTIAL / 18 STILL OPEN.
- **Audit #5:** 4/5 majors FIXED, T2-M1 PARTIAL (in-process rollback
  complete; process-death limb missing — `recoverRetainedJournal()`
  has zero production call sites, no boot hook); minors 5 FIXED /
  3 PARTIAL / 1 STILL OPEN (T2-m6).
- **Stream B (media wave) BLOCKED — 0 built.** Execution-risk flag
  tripped 6 Dec ~10:33 CST on the first `git fetch origin main`
  (call `call_01a24c311cb770f28474d73bde6e480d`). No worktree/branch/PR;
  no files touched. Detail:
  `~/workspace/tagger-prs/audit4/stream-b-blocked-2026-12-06.md`
  (workspace-local).
- Sharpest open items: TG-1 (EmbeddingGemma downloads lack SHA-256
  verification — llama wave #176 shipped `gguf-hash` as the answer,
  wiring still owed); TG-2 (no NDK hardening / 16 KB flag); TG-3
  (T2-M1 narrowed, not closed); T6-M2 (llama.cpp has no downloader —
  gap confirmed by REA pass 2); T3-MAJ1 (no central ThumbnailRepository;
  `loadPhotoThumbnail` rotation on fallback only, artwork leg unrotated).

## Hardware quirks

- **Moto G 5G (2025, Android 16), serial `ZT4222BMWN`** — the
  requirement device. Device legs still owed: T4Q3 first measured run,
  T7-R2 device check, splash cold-start, Stream A crash/corrupt-restore
  legs. Do not claim Moto G coverage from the VM.
- **BLU B160V (BLU View 5), serial `7040016025040287`, Android 14 /
  API 34** — USB-connected to Glenn's laptop. T4Q1 rotation-acceptance
  device scope (Moto G only, or Moto G + BLU) is QA-D14 — undecided.
- **Glenn's laptop local main is diverged.** Never reset, merge, or
  pull into it. Fresh worktrees only. Laptop work merges only as PRs
  from rebased branches, green CI + MERGEABLE/CLEAN.
- **This VM has no Java/Android SDK and no device.** Flutter/Gradle
  gates cannot run here. Flutter 3.47.7 exists at
  `~/workspace/flutter-sdk/flutter/bin/flutter` on the VM, but the
  gates that matter run on Glenn's laptop.
- `/tmp` on this VM is wiped mid-task and nearly full — keep working
  files under `~/workspace/`, never `/tmp`.

## Post-mortems (durable lessons, earned the hard way)

1. **Never chain a branch delete after a merge.** 4 Dec 2026: a failed
   draft-PR merge was followed by the chained delete, which removed
   the PR's head branch and auto-closed the PR. Prune only after
   confirming the merge succeeded, as a separate step.
2. **Never merge on a fabricated padded SHA.** Merges were attempted
   with invented `--match-head-commit` SHAs; GitHub rejected them,
   nothing merged. Copy SHAs verbatim from tool output only.
3. **A handbook merge silently dropped the index.** A PR merge dropped
   the handbook index + entries; the next chain audit caught it and a
   follow-up restored it. Sequential handbook PRs collide on
   `docs/handbooks/README.md`: only the first merges cleanly; the rest
   need rebase + cumulative README handling. That is the known pattern,
   not a new problem.
4. **Draft PRs cannot merge via the API.** Mark ready first
   (`gh pr ready N`), then squash-merge.
5. **The execution-risk flag is a hard stop.** Stream B died on its
   first action (6 Dec ~10:33 CST). No retry, no route-around, no
   doing the same work through another tool. Report exactly what
   tripped and wait for Glenn's call.
6. **The VM coordinator route is stopped.** A reconciliation
   coordinator's answer was removed by safety classifiers (6 Dec
   2026). Do not recover it, re-create it, or continue that delegation
   from the VM. Reconciliation is gated to the laptop.

## Decisions still Glenn's (do not settle in a PR body)

- **Spec §11** (workspace-local work orders): D5/D7 (disk-space rule
  2x vs 1.5x; Q5_1 swap), D11-a/b, D12-a/b/c/d, D3, D10, QA-D12/D13/
  D14/D16, Audio D1 (Whisper migration), Sensors D3, Dart/Flutter
  D1–D6, Git/CI-CD D1–D7, Local AI D6/D10, Offline Doc D7, Slice-5
  allowlist A1–A7, Hands-free D2/D3, Mutagen keep-or-drop, S15
  `FLAG_SECURE` scope, C9 release practice.
- Full list with options: work-orders spec §11 (workspace-local).
  None of these is decided here.

## Standing rules (pointers, not copies)

- Shared GGUF store: `Documents/.Sovereign_GGUFs` via SAF, never
  storage root. Tagger has live GGUF surface — the rule is active.
- Merge rule: green CI on the head + MERGEABLE/CLEAN, drafts ready
  first, squash-merge, prune after confirming, red stays open.
- Sentinel naming is locked; PR-M (`spider.py` / `updater.py`) is
  blocked; QA D15 is the one-JSON-per-run shape.
- Genesis header on new files. Explicit-path staging only. Full code
  only, no TODO stubs.
