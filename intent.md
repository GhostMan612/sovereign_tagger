<!-- Genesis: new file, 8 Dec 2026 — Sovereign Tagger repo-root cognitive file, 4-file protocol. Adapted from Vision-Engine's template (PR #47, head ccd0ada); content is Tagger-specific, not copied. -->
# intent.md — Sovereign Tagger

**What this file is.** Sovereign Tagger's repo-root cognitive file under
the 4-file Cognitive Root Protocol. The north star, the locked decisions,
the active milestone and its Work Orders, and the explicit non-goals.
Updated per milestone or decision lock; finished phases move to history,
not to the bin. Distinct from the Codex Brain skill and from the
Drive/SQLite Codex store.

## North star

Tag Glenn's own media library correctly, entirely on-device. A file the
app touches comes out named by the locked Sentinel policy, matched by
GhostBrain against real catalog evidence, edited by Forge with
write-status discipline — and nothing ships on a claim the gates did
not prove.

## Where the product stands (verified live 8 Dec 2026 ~01:50 CST)

- Main: `e81b487` ("docs(handbooks): update CV / OCR / Drone 10-Pack
  Masterbook to v1.1 Patched (#143)"). The handbook landing run is in
  progress — the 16 handbook PRs (#117/#132–#146) have landed; only
  4 PRs remain open.
- Open PRs: **4 total** — #145 and #146 (handbook, ready for review),
  #147 (knowledge-base closeout decisions + repo-state snapshot,
  draft — owned by the landing coordinator, needs its own correction/
  refresh first), #177 (state handoff, draft — `docs/state/` is NOT
  on main yet; see `memory.md`).
- Zero open code PRs. All audit waves that were buildable from this VM
  are merged; Stream B (media wave) is still 0 built — blocked on an
  execution-risk flag (see `memory.md`).
- Handbooks: 16 books on main (`docs/handbooks/`, 15 PDFs + `README.md`).
- Splash screen merged (#183, main `0138e6c`): Layers 1+2 landed,
  Layer 3 pre-existing. Device gate owed: Moto G cold-start check.

## Locked decisions

- **Sentinel naming policy — LOCKED 11 Nov 2026.** Filename
  `TT - Album Artist · Title.ext` (U+00B7); `ft. X & Y` at end of
  TITLE/ARTIST; ALBUM_ARTIST main artist only; find-only v1, on-device
  only, no hub. See `soul.md`.
- **GGUF store — `Documents/.Sovereign_GGUFs` via SAF, never storage
  root.** Canonical for ALL Sovereign Android apps (Glenn, 6 Dec 2026,
  re-confirmed 7 Dec). Tagger has live GGUF surface (llama.cpp local
  models, Whisper) — the rule is active here, not just recorded.
- **QA D15 — one JSON file per QA run** at
  `docs/qa/runs/<date>_<sha>.json`; status `pass | fail | flaky |
  quarantined`. Settled by Glenn, 6 Dec 2026. Overrides the audit #6
  `.jsonl` recommendation.
- **Auto-merge order (Glenn, 7 Dec 2026 ~17:17 CST):** merge only after
  CI is verified green on the PR head AND the PR is MERGEABLE/CLEAN;
  mark drafts ready first; squash-merge; prune the branch only after
  confirming the merge, as a separate step, never chained; red stays
  open. Applies to handbook and knowledge-base draft PRs too.
- **Glenn's retry rule = 2 (never 3).** C3 overturned (Trivy license
  findings DO carry severity — keep the `severity:` line). D11 SHAs
  resolved (checkout v4.2.2, sbom-action v0.24.4, trivy-action v0.36.0).
  D12 carve-out mechanism designed (`.license-waivers.json` +
  `tools/check_license_waivers.py` + `LICENSES.md` policy section).
- **PR-M:** `spider.py` / `updater.py` are not to be touched.

## Active milestone — land what is left, in order

- **Doc merges (#145, #146, #147):** owned by the landing coordinator.
  #147 merges LAST, after its own correction/refresh. The known
  collision: sequential handbook PRs collide on
  `docs/handbooks/README.md` — only the first merges cleanly; the rest
  need rebase + cumulative README handling.
- **State handoff (#177):** `docs/state/` + refreshed `REPO_STATE.md`
  + canonical artifact chain. Draft, head `b60ad72`. Refresh after the
  doc merges settle; it was triaged against pre-wave-1 main and is
  stale for the wave-1/wave-2 landings.
- **Stream B (media wave, audit #4):** T3A/T3D/T3B/T3C/T6B — 0 built.
  Blocked on the execution-risk flag tripped 6 Dec ~10:33 CST on a
  `git fetch origin main`. Needs Glenn's call (go-ahead on the flagged
  action, laptop route, or build off a stale base with API-route
  rebases). Do NOT retry the flagged action.
- **Device legs (Moto G 2025, serial `ZT4222BMWN`):** T4Q3 first
  measured run, T7-R2 device check, splash cold-start check, Stream A
  crash/corrupt-restore legs — all Glenn-side, none asserted from
  this VM.

## Work Orders (build instructions, not authorization)

- **Local-model work orders** (VM-side work record, workspace-local —
  not in-repo): `~/workspace/your_files/sovereign-tagger-local-model-workorders-2026-12-06.md`.
  §0 is the finished-work ledger; §8 is the build queue (one PR at a
  time, draft first, merge only if green + MERGEABLE/CLEAN); §11 is
  the open-decision list — Glenn's only, never decided in a build.
- **REA auto-copy:** pass 1 + pass 2 done (read-only, no code copied
  in the reports); wave 1 (#171–#176) + wave 2 (#178–#182) merged —
  11 copies on main. Building gated on Glenn's go; permissive code
  only with attribution, GPL/AGPL as clean-room specs.
- **License-gate workflow (OSS5-A, PARTIAL):** the four non-workflow
  files merged (#149); the workflow file itself never landed — Glenn
  applies it via browser/laptop. Until then there is no SBOM, no Trivy
  run, no artifact; the gate is designed/coded/tested/policy-documented
  but unwired.

## Explicit non-goals

- No hub, no cloud sync by default. No streaming client.
- No Slice 5 allowlist classes A1–A7 (all OFF — needs Glenn's approval).
- No Argon2id (PBKDF2-600k built; Argon2id not — D-T2-2).
- No Room media index until decided. No native-layer export atomicity
  audit until Offline Doc D7 is decided.
- No Whisper migration (FFmpegKit filter → whisper.cpp JNI) until
  Audio D1 is decided.
- No re-freeze or release-practice change until C9 is decided.
