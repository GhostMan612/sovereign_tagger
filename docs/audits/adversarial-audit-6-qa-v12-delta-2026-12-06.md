# Sovereign Tagger — Adversarial Audit #6: QA v1.2 Delta Track (6 Dec 2026)

**Head:** `de0942a` (GhostMan612/sovereign_tagger, verified via `git log origin/main` at
start of track; unchanged since audit #5). **Verdict: DELTA — audit #5's NOT RECONCILED
verdict stands unchanged.** No new Blocker/Major/Minor findings. One book-side gap
closed (QA-D11), one book note added (C10), one plan amended (PR-T4Q3).

**Scope:** exactly ONE content change site — the Pack 9 p.1 QA-M15 callout revised in
Testing & QA Masterbook v1.2 (PR #117 updated in place, commit `65e6fe2`, branch
`docs/handbooks-ffmpeg-qa-2026-12-04`; the Media/FFmpeg PDF on that branch is
untouched). Notes: `~/workspace/research_notes/qa-master-handbook-notes.md`,
"Changelog — 10-pack v1.1 → v1.2" + Decisions (v1.2) D15–D17 only. Everything else
is v1/v1.1, already audited in audit #5 — not re-audited. Read-only track; no commits,
pushes, PRs, merges, or repo edits. Glenn is sole merge authority.

## What v1.2 changed (book side)

- **C2 FIXED.** The QA-M15 callout now reads "QA-M15: Physical-Device Result Format
  **(24h Flake SLA)**": "Store runs in `docs/qa/device_results.json`:
  {`timestamp_utc`, `suite_name`, `device_model`, `android_api`, `git_sha`,
  `cold_start_ms`, `peak_rss_mb`, `status`}. Fix or quarantine flakes within 24 h."
  Three of the four v1.1 gaps close at once: storage location specified, timestamp
  added (`timestamp_utc`), test/suite name added (`suite_name`). The fourth (no
  example JSON) closes too — the field list IS the example, printed as a JSON object.
- **C4 PARTIALLY RESTORED.** The 24h number is back in the book — but only for flakes,
  inside the M15 callout. The standalone "Quarantine Policy (Zero Broken Windows)"
  callout is NOT restored. D13 remains the authority for red builds generally.
- **C1 UNCHANGED.** QA-M14 callout byte-identical to v1.1.
- **C5 STILL DROPPED.** Test-data builders — regression stands, carried as standing
  practice (QA-R2).
- **C6/C7 STILL WRONG.** Pack 3 `@v4` pins and `--cov-fail-under=80` hard gate,
  unchanged (verified in the v1.2 extraction by the notes; not re-verified as new
  findings here, per delta scope).
- **C10 NEW (book note).** The v1.2 Title metadata — "Full QA-M14/QA-M15" — overstates
  the patch: only M15 changed. Do not cite the title as evidence M14 was revised.

## Verification against main `de0942a` (all by targeted `git show` / `git grep` on origin/main)

| Claim | Evidence on `de0942a` | Standing |
|---|---|---|
| No device-results log exists | `git grep "device_results" origin/main` → zero hits; `git ls-tree -r origin/main docs/qa/` → empty (no `docs/qa/` at all) | **T4Q-M2 STANDS** (audit #5 MAJOR, unchanged) |
| No timestamp/suite fields anywhere | `git grep "timestamp_utc\|suite_name" origin/main` → zero hits; `git grep "cold_start_ms\|device_model\|peak_rss"` → zero hits | **T4Q-M2 STANDS** |
| README baseline still unbacked | `README.md:323` "Measured Baseline (Moto G 2025)" table; `:327` Cold Startup `<850 ms` to interactive UI; no run record behind any row | **T4Q-M2 STANDS** |
| QA-D11 (book had no timestamp/suite name) | v1.2 format now prints `timestamp_utc` + `suite_name` | **QA-D11 CLOSED** (book-side) |
| T4Q-M1 (zero rotation/rebuild-survival tests) | Out of delta scope (C1 unchanged); stands exactly as filed in audit #5 | **STANDS, not re-audited** |

## What moves

- **PR-T4Q3 is AMENDED, not superseded.** Its core stands (log + README, qualify
  `README.md:321–330`, first measured run on the Moto G). Its basis changes: the
  format is now the book's v1.2 field list adopted verbatim, the storage path moves
  to the book's `docs/qa/` directory, and the 24h flake SLA is now citable from the
  book (D16). Draft: `~/workspace/tagger-prs/audit6/pr-bodies/pr-t4q3-v12-amendment-body.md`.
  - Field list: `timestamp_utc`, `suite_name`, `device_model`, `android_api`,
    `git_sha`, `cold_start_ms`, `peak_rss_mb`, `status` (v1.2 verbatim) + extensions
    `schema_version`, `test`, `evidence` (carried from PR-T4Q3, marked as extensions
    beyond the book, with reasons).
  - `status` enum: book leaves it unstated; plan adopts `pass | fail | flaky |
    quarantined` (D15 recommendation).
  - File shape: D15 decision — plan recommends `docs/qa/device_results.jsonl`
    (book's directory + stem, JSONL extension making the append-only line shape
    explicit) over the book-verbatim `docs/qa/device_results.json` array, because a
    JSON array rewrites on every append and merges poorly across concurrent device
    runs. Single accumulating file in the book's sense; append-only lines in
    practice. Glenn decides.
  - Log README cites the book for the 24h **flake** SLA only; D13/QA-R1 remain the
    authority for red builds generally (D16).
- **C4 recorded as partially restored.** QA-R1 (24h quarantine SLA as a workspace
  rule) still stands; the book now corroborates the number for flakes. Do not claim
  the book restored the Quarantine Policy — it did not.
- **C5 carried forward** as standing practice (QA-R2), not a book finding.

## What stands (unchanged from audit #5)

- T4Q-M1 (MAJOR): zero rotation / rebuild-survival / process-death tests — stands
  exactly as filed; PR-T4Q1 untouched by v1.2.
- T4Q-M2 (MAJOR): no device-results log; README baseline unbacked — stands; only its
  fix shape is now book-specified.
- T4Q-m1/m2/m3 (minors): unguarded `.listen()`s, `SovereignAudioHandler` dispose,
  no process-death restore test — untouched by v1.2.
- All other audit #5 findings (T2 backup majors/minors, OSS delta) — untouched; not
  re-audited. Audit #3's C1–C4 and Q2/Q10 (W2-11/W2-16) — untouched; W2-11/W2-16
  still not built, awaiting Glenn's go-ahead.

## Findings

**0 new findings** (0 Blockers, 0 Majors, 0 Minors). The delta changes the book, not
the code: the repo gap (T4Q-M2) is identical to audit #5; only its prescribed fix
shape moved.

**Book note (INFO-class, not a repo finding): T6-C10** — v1.2 Title metadata "Full
QA-M14/QA-M15" overstates the patch scope (only M15 changed; QA-M14 byte-identical).
Same class as the v1.1 metadata note. Record it so nobody cites the title as evidence
M14 was revised.

## Decisions for Glenn (listed, never decided by the audit)

- **D15** — Adopt the v1.2 M15 field list verbatim (recommended: yes) and decide the
  file shape: single accumulating file as printed (`docs/qa/device_results.json`)
  vs one-file-per-run vs the plan's recommended `docs/qa/device_results.jsonl`
  (book's path family, append-only lines). Also decide the `status` enum
  (recommended `pass | fail | flaky | quarantined`).
- **D16** — Cite the book for the 24h **flake** SLA only; keep D13 as the authority
  for the general red-build rule.
- **QA-D12 (carried)** — Device serials in the repo? (`ZT4222BMWN` is already in
  `COLD_START.md:28`, so not new exposure — but confirm.)
- **QA-D13 (carried)** — README §8 numbers: qualify (recommended) or strike?
- **QA-D16 (carried)** — Build order: PR-T4Q1 → PR-T4Q2 → PR-T4Q3 recommended.

## Process notes

- No execution-risk flag tripped on any read in this track (targeted `git show` /
  `git grep` on `origin/main` and plain file viewing only; no fetch/clone/rebase,
  no broad exec sweeps). No repo edits, no commits/pushes/PRs/merges.
- Python suite not re-run: the delta touches no code, and audit #5 re-ran it twice
  on this same head (116 tests, OK). Dart suite, `flutter analyze`, and all
  on-device behavior remain unverifiable from this VM — stated, never claimed.
- PR #117 v1.2 placement verified: OPEN, retitled "(v1.2 Patched)", head `65e6fe2`.
