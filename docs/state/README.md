# docs/state — live-state index (Sovereign Tagger)

State-handoff snapshot placed 7 Dec 2026, refreshed 12 Dec 2026 to main
`d2e6cc0` (living-repo refresh). This directory is the repo's live-state
record: what main is, what's open, what's decided, and where the work
lives. It is a snapshot, not a source of truth for code — code on main is
the truth; this index says where to look and when it was last verified.

## What lives here

| File | What it is | Verified |
|------|-----------|----------|
| `REPO_STATE.md` | Refreshed repo snapshot — head, open PRs, audit state, decisions, standing rules | Live via `gh api`, 12 Dec 2026, head `d2e6cc0` |
| `reconciliation-ledger-2026-12-08.md` | Recon-run finding ledger (76 rows, NOT RECONCILED) + 8 Dec addendum (post-ledger merges, worktree verdicts) | Placed 8 Dec 2026, head `f827786` |
| `laptop-handoff-2026-12-08.md` | Laptop handoff spec — snapshot written 8 Dec 2026 04:00 CST (main `cf43e4b7` at write time; main has since advanced — see `REPO_STATE.md`) | Placed 8 Dec 2026, head `f827786` |
| `living-repo-self-aware-scan-2026-12-08.md` | Side-chat scan for prior "living repo" / "self-aware" mentions — 27 Glenn-authored mentions across 9 chats; first "live and self-aware repo" 6 Dec main chat; first "living repo" 7 Dec 23:38 Metro IntelliTrip | Placed 8 Dec 2026, head `2ed5dd4` |
| `masterbook-recheck-2026-12-08-1428.md` | Fresh Codex Brain re-check, 8 Dec 2026 ~14:28 CST — verdict NEEDS-UPDATE, NEED-NEW none; Drive 66 sets + 1 zip (+2: ML Kit, Three.js — neither belongs on Tagger); 7/20 placed books stale (revised from 10/20) | Placed 8 Dec 2026, head `40dc9e9` |
| `masterbook-recheck-2026-12-09.md` | Fresh Codex Brain re-check, 9 Dec 2026 ~07:23 CST — verdict NEEDS-UPDATE, NEED-NEW none; Drive 84 sets + 1 zip (+18 since 14:28); none of the 13 new domains belongs on Tagger; Graphics v1.1, Gradle v1.2, MCP v1.1 available on Drive | Placed 9 Dec 2026, head `cba31e71` |
| `laptop-handoff-refresh-2026-12-09.md` | Laptop handoff refresh — delta vs the 8 Dec handoff: REA auto-copy/distill rounds 1–2 complete (#201–#210), recon round 2, flake finding, device/decision gates | Placed 9 Dec 2026, head `cba31e71` |
| `flake-fix-2026-12-09.md` | Flake-fix report — `tab_grabber_download_tasks_test.dart` race in `DownloadTaskStore.save()` (production, not the test); fixed by #215, merged `cba31e71` | Placed 9 Dec 2026, head `cba31e71` |
| `flake-fix-diagnosis-2026-12-09.md` | Companion diagnosis notes for the flake fix — CI failure signatures, hypotheses H1/H2, repro plan | Placed 9 Dec 2026, head `cba31e71` |
| `handbook-updates-verification-2026-12-09.md` | Handbook-updates verification record — Graphics v1.1, Gradle v1.2, MCP v1.1: 33/33 Drive files md5-verified, thin-PDF caveat resolved (Type 3 fonts); placed as #212–#214 | Placed 9 Dec 2026, head `cba31e71` |
| `artifact-chain/` | Canonical artifact chain (16 files) — intent, spec, plan, review, templates | Tree B verbatim + one folded-in file, see below |
| `headset-controls-spec-2026-12-29.md` | Headset-controls audit + feature spec (20 gaps, §5 build order, §7 decisions) — steps 1–2 in PR #239, steps 3–4 (auto-resume opt-in default OFF, QS tile, app shortcuts) in PR #240, round 3 multi-press mapping (double=previous, triple=next, toggle default ON) built 29 Dec 2026 on Glenn's order; Android Auto/long-press parked | Audited live main `a4ab2939`, 29 Dec 2026 |
| `README.md` | This index | — |

## The artifact chain — canonical-tree decision

Two artifact-chain trees existed in the workspace. They are **not**
byte-identical, despite the inventory's claim. The canonical tree is
**`sovereign_tagger_audit/docs/artifact-chain/` (tree B)** — the one placed
here. Evidence, verified live via the GitHub API:

- The `CHAIN.md` on remote main at `docs/artifact-chain/` is **byte-identical**
  to tree B's `CHAIN.md` (verified by content fetch + diff).
- The remote file set matched tree B exactly at placement time: 15 files,
  including `spec/sentinel-slice5.md`, and no `plan/sentinel.md`. The
  8 Dec 2026 chain refresh added `plan/sentinel.md` to `docs/artifact-chain/`
  as well, so both on-main chain trees are now 16 files, identical.
- Tree A (`~/workspace/sovereign-tagger/artifact-chain/`) is the pre-slice-5
  local snapshot as of the 11 Nov 2026 push (`898eefc`, 14 files). Its
  `CHAIN.md` lacks the slice-5 section and records the push instead.

Differences between the trees, all accounted for:

- `spec/sentinel-slice5.md` — only in tree B (canonical). In the placed tree.
- `plan/sentinel.md` — only in tree A. **Folded in here** as
  `artifact-chain/plan/sentinel.md` with attribution: it is the Sentinel
  plan (DRAFT, written 11 Nov 2026, base main `b8fdbe6`), the plan behind
  the locked Sentinel naming policy. Tree B's `CHAIN.md` said it "lives
  only in the local chain" — that line was superseded for this snapshot by
  the placement, and the 8 Dec 2026 chain refresh placed the plan in the
  live chain too (`docs/artifact-chain/plan/sentinel.md`), so both on-main
  trees now hold it. The other 15 placed chain files are tree B verbatim,
  so the placed tree is tree B plus the folded-in plan (16 files), not a
  third variant.
- `CHAIN.md` — differs only by the two sections above (slice-5 section in
  B, push record in A). The placed copy is tree B's.

Relationship to the live chain: `docs/artifact-chain/` on main is the live
chain (tree B + the folded-in plan, 16 files). `docs/state/artifact-chain/`
is this handoff's snapshot of it — the two trees are identical as of the
8 Dec 2026 chain refresh. If the two drift, main wins and this snapshot
needs a refresh.

## Relationship to PR #147 — MERGED

PR #147 merged 8 Dec 2026 (squash `345ae41`) with the §3 corrections
applied (audits #4/#5/#6 DONE, the correct `createWriteRequest()` statement
at `MainActivity.kt:716`, QA delta done, PR table + head refreshed).
`docs/REPO_STATE.md` + `docs/decisions/masterbook-closeout-2026-12-06.md`
are now on main. Sweep finding TG-6 (`docs/REPO_STATE.md` absent on main)
is now addressed at both locations: `docs/REPO_STATE.md` on main and
`docs/state/REPO_STATE.md` here.

## Sweep staleness

The 7 Dec 2026 full-repo sweep (`~/workspace/sweeps/2026-12-07/`,
TG-1..TG-10, 0 blocker / 4 major / 6 minor) audited main `5f90028`,
**pre-REA-wave-1**. Main is now `f827786` (waves 1+2, splash #183, 16
handbook merges, #147, recon #185/#187/#194/#192/#195/#186/#188, handbooks
#191/#193, chain refresh #196 — all merged after the sweep). The sweep
itself now lives in the repo at `docs/audits/sweep-2026-12-07.md`.
TG-1 and T6-M2 were addressed after the sweep
(#176 and #174 respectively); TG-3 addressed by #194 (T2-M1 boot hook);
TG-4 (handbook PRs) and TG-6 (REPO_STATE) are addressed as of 8 Dec;
TG-7/TG-8 addressed by #186 (merged `af27268`); the sweep's "Already covered"
audit #5 list is stale on the backup-wave fixes, and its T4-M3/T6-M1
"still open" listing conflicts with audit #7 — see `REPO_STATE.md` for
the per-finding status. Treat the sweep as a `5f90028` record, not a
current one.

## Inventory — what was placed vs what stays in the workspace

Full file list (110 files):
`~/workspace/inventory-2026-12-07-tagger-lexiforge-indiosint/tagger.tsv`.

**Placed in this PR:** `REPO_STATE.md`, `artifact-chain/` (16 files),
this `README.md` — 18 files under `docs/state/`.

**Placed 8 Dec 2026 by the living-repo placement (this refresh) — no
longer workspace-only:**

- Audit reports 2–7 + audit #7 track reports + 7 Dec sweep: now in the
  repo at `docs/audits/` (index: `docs/audits/README.md`). Audit #1 was
  already on main at `docs/adversarial-audit-2026-12-04.md`.
- REA pass 1 + pass 2 reports + auto-copy run log: now in the repo at
  `docs/rea/` (index: `docs/rea/README.md`).
- Local-model workorders: now in the repo at
  `docs/audit-workorders/local-model-workorders-2026-12-06.md` (§0
  updated to main `f827786`).
- Recon ledger + laptop handoff: now in this directory (see the table
  above).

**Still in the workspace only (not placed):**

- `.blueprints/` (RULES / SESSION_HANDOFF / CURRENT_STATE / ROADMAP /
  ARCHITECTURE / BLUEPRINTS) — the audit workspace's tracked docs; they
  live in the repo at `.blueprints/` already, not placed by this handoff.
- Poweramp clean room (`~/workspace/rea-cleanrooms/sovereign-tagger/poweramp/`)
  — decompiled proprietary code, understanding-only, never placed in any
  repo.
- Placement work dirs (payload JSONs, CI logs, scratch repros):
  `~/workspace/tagger-prs/{chain-investigation,shepherd-2026-12-08,fix-red-2026-12-08,living-repo-2026-12-08}/`
  — referenced from the ledger / REPO_STATE, not placed. Reusable scripts:
  `shepherd-2026-12-08/rebase_api.py` (pure-API rebase),
  `fix-red-2026-12-08/push_fix.py` (single-file API push).

## What landed since the 7 Dec placement

- REA auto-copy wave 2 (Phonograph C7, Picard C8, Kid3 C9, Poweramp C10,
  whisper C11) — all 5 merged 7 Dec, main `921aab34` → `ecf45085`.
- Splash #183 merged 7 Dec (squash `0138e6c`).
- Handbooks DONE 8 Dec (Glenn: "Place them all") — all 16 handbook PRs
  merged one at a time with a rebase + cumulative README index
  (#117, #132–#146); #144 closed unmerged as a byte-identical duplicate
  of the OSS v1.1 PDF already on main.
- #147 merged 8 Dec (squash `345ae41`) with the §3 corrections.
- Recon run 8 Dec: #185 (T3-M2/T3-M6, squash `ea6db5c`), #187 (root
  `memory.md` refresh, squash `332baa5`), #194 (T2-M1/TG-3 boot hook,
  squash `cf43e4b7`) merged; #191 (Kotlin 4-Pack, squash `06366c8`) and
  #193 (Python & API 4-Pack, squash `5f40b69`) merged — 20 handbook PDFs
  on main; the 4-file foundation (`soul.md` / `intent.md` / `memory.md` /
  `brain.md`) is on main at the repo root. Codex Brain re-check 8 Dec
  ~03:20 CST: verdict NEEDS-UPDATE (10/20 placed books stale).
- Fresh Codex Brain re-check 8 Dec ~14:28 CST (report in this directory):
  verdict NEEDS-UPDATE, NEED-NEW none; Drive 66 sets + 1 zip (+2: ML Kit,
  Three.js — neither belongs on Tagger); 7/20 placed books stale (revised
  from 10/20 — Audio, Multimedia, Gradle, Kotlin now CURRENT on fresh
  range-form evidence).
- This snapshot was refreshed to main `cf43e4b7` after all of the above
  settled. Open PRs at refresh time: 5 reconciliation-run drafts (#186,
  #188, #190, #192, #195) + this refresh PR.
- Recon run closed 8 Dec: #192 merged (squash `688fef6`), #195 merged
  (squash `7064be2`), #186 merged (squash `af27268`), #188 merged (squash
  `f827786`), #196 chain refresh merged (squash `3aed906`). #190 is the
  only open PR (draft, device-gated — Moto G EXIF 6/8 check owed).
- Living-repo placement 8 Dec (Glenn, ~08:22 CST: "We want our local
  laptop team to be able to git pull then see exactly where we stand in
  the repo and be able to pick up right where we left off"): audits #2–#7
  + sweep + REA reports + recon ledger + laptop handoff + workorders spec
  placed in the repo (`docs/audits/`, `docs/rea/`, `docs/state/`,
  `docs/audit-workorders/`); harness cleaned (33 dead worktrees removed,
  ~23 GB freed); this snapshot refreshed to main `f827786`. Open PRs at
  refresh time: #190 only + this placement PR.
- Living-repo push 9 Dec (Glenn, ~14:30 CST: "Push everything"): fresh
  Codex Brain re-check 9 Dec ~07:23 CST (report in this directory;
  verdict NEEDS-UPDATE, NEED-NEW none; Drive 84 sets + 1 zip), laptop
  handoff refresh, flake-fix report + diagnosis (#215 merged `cba31e71`),
  handbook-updates verification (#212–#214 merged); main `cba31e71`;
  #190 the only open PR (draft, device-gated).

## What is NOT here

Soul/intent/memory/brain foundation files now exist at the repo root
(placed by the reconciliation run, 8 Dec 2026) — the "none exist" line from
the 7 Dec placement is superseded. No decompiled content: the Poweramp
clean room (`~/workspace/rea-cleanrooms/sovereign-tagger/poweramp/`) stays
outside any repo; only behavioral specs from it crossed into the REA
pass-2 report.
