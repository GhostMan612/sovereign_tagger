# docs/state — live-state index (Sovereign Tagger)

State-handoff snapshot placed 7 Dec 2026, refreshed 8 Dec 2026 to main
`cf43e4b7`. This directory is the repo's live-state record: what main is,
what's open, what's decided, and where the work lives. It is a snapshot,
not a source of truth for code — code on main is the truth; this index
says where to look and when it was last verified.

## What lives here

| File | What it is | Verified |
|------|-----------|----------|
| `REPO_STATE.md` | Refreshed repo snapshot — head, open PRs, audit state, decisions, standing rules | Live via `gh api`, 8 Dec 2026, head `cf43e4b7` |
| `artifact-chain/` | Canonical artifact chain (16 files) — intent, spec, plan, review, templates | Tree B verbatim + one folded-in file, see below |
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
**pre-REA-wave-1**. Main is now `cf43e4b7` (waves 1+2, splash #183, 16
handbook merges, #147, recon #185/#187/#194, handbooks #191/#193 — all
merged after the sweep). TG-1 and T6-M2 were addressed after the sweep
(#176 and #174 respectively); TG-3 addressed by #194 (T2-M1 boot hook);
TG-4 (handbook PRs) and TG-6 (REPO_STATE) are addressed as of 8 Dec;
TG-7/TG-8 are in flight in open draft #186; the sweep's "Already covered"
audit #5 list is stale on the backup-wave fixes, and its T4-M3/T6-M1
"still open" listing conflicts with audit #7 — see `REPO_STATE.md` for
the per-finding status. Treat the sweep as a `5f90028` record, not a
current one.

## Inventory — what was placed vs what stays in the workspace

Full file list (110 files):
`~/workspace/inventory-2026-12-07-tagger-lexiforge-indiosint/tagger.tsv`.

**Placed in this PR:** `REPO_STATE.md`, `artifact-chain/` (16 files),
this `README.md` — 18 files under `docs/state/`.

**Not placed — they stay in the workspace, listed here with paths:**

- Audit reports 1–7: `~/workspace/your_files/sovereign-tagger-adversarial-audit-*.md`
  (incl. the audit #7 re-verification, 6 Dec 2026)
- REA pass 1 + pass 2 reports:
  `~/workspace/your_files/sovereign-tagger-rea-2026-12-07.md`,
  `~/workspace/your_files/sovereign-tagger-rea-pass-2-2026-12-07.md`
- Local-model workorders:
  `~/workspace/your_files/sovereign-tagger-local-model-workorders-2026-12-06.md`
  (the working spec; §0 carries the running state log)
- REA track files + wave-1 run log:
  `~/workspace/tagger-prs/rea-2026-12-07/`,
  `~/workspace/tagger-prs/rea-pass2-2026-12-07/`,
  `~/workspace/tagger-prs/rea-copy-2026-12-07/RUN_LOG.md`
- Audit #7 track reports: `~/workspace/tagger-prs/audit7/track-reports/`
- 7 Dec sweep: `~/workspace/sweeps/2026-12-07/sovereign_tagger.md` (+
  `tagger-tree.txt`)
- `.blueprints/` (RULES / SESSION_HANDOFF / CURRENT_STATE / ROADMAP /
  ARCHITECTURE / BLUEPRINTS) — the audit workspace's tracked docs; not
  placed in the repo by this handoff.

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
- This snapshot was refreshed to main `cf43e4b7` after all of the above
  settled. Open PRs at refresh time: 5 reconciliation-run drafts (#186,
  #188, #190, #192, #195) + this refresh PR.

## What is NOT here

Soul/intent/memory/brain foundation files now exist at the repo root
(placed by the reconciliation run, 8 Dec 2026) — the "none exist" line from
the 7 Dec placement is superseded. No decompiled content: the Poweramp
clean room (`~/workspace/rea-cleanrooms/sovereign-tagger/poweramp/`) stays
outside any repo; only behavioral specs from it crossed into the REA
pass-2 report.
