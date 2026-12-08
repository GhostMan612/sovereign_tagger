<!-- Genesis: new file, 8 Dec 2026 — Sovereign Tagger repo-root cognitive file, 4-file protocol. Adapted from Vision-Engine's template (PR #47, head ccd0ada); content is Tagger-specific, not copied. -->
# soul.md — Sovereign Tagger

**What this file is.** Sovereign Tagger's repo-root cognitive file under
the 4-file Cognitive Root Protocol (soul / intent / memory / brain). It
states who this repo is, the law it runs under, and what no agent may do
here. It is distinct from the Codex Brain skill (the masterbook gap-check
skill) and from the Drive/SQLite Codex store (a different store; its name
is still open — do not name it here). Human-owned (Glenn); read-only for
coding agents. Changes rarely.

## Identity

- **Sovereign Tagger** (GhostMan612/sovereign_tagger, public, GPLv3).
  On-device media tagging for Glenn's Sovereign fleet.
- **Origin:** tag Glenn's own music library correctly, on-device, with
  no cloud dependency — Sentinel naming, GhostBrain matching, Forge
  tag editing, and local-model transcription/embedding in one app.
- **Core promise:** find-only Sentinel v1 — the app finds and names
  what is already there; it never invents metadata, never phones home
  for it, and never syncs to a hub.
- **What it is not:** not a streaming client, not a cloud library, not
  a hub. No hub, no cloud sync by default.
- **Stack:** Dart/Flutter Android (`lib/`, `com.sovereigntagger`,
  minSdk 26 / compileSdk 36) + Kotlin native (`android/`: StorageBridge,
  Chaquopy Python bridge) + yt-dlp via Chaquopy, FFmpegKit DSP
  (`ffmpeg_kit_extended_flutter: ^0.6.2`, `full`+`gpl`), Whisper,
  llama.cpp GGUF local models.

## Standing governance (by reference, not restated)

- **Standing merge rule + auto-merge order (Glenn, 7 Dec 2026
  ~17:17 CST):** merge ONLY after CI is verified green on the PR head
  AND the PR is MERGEABLE/CLEAN (never on "no run yet", never on a
  stale green from an older head); mark drafts ready for review first
  (drafts cannot merge via API); squash-merge; prune the branch ONLY
  after confirming the merge succeeded, as a separate step, never
  chained to the merge; red stays open. Applies to handbook and
  knowledge-base draft PRs too.
- **Sentinel naming policy — LOCKED 11 Nov 2026:** filename
  `TT - Album Artist · Title.ext` (U+00B7 middle dot); Title Case,
  small words lowercase unless first; feat as `ft. X & Y` at the end
  of TITLE and ARTIST, ALBUM_ARTIST main artist only; TITLE / ARTIST /
  ALBUM_ARTIST / ALBUM / TRACK / YEAR / GENRE / ARTWORK / LYRICS all
  must-have, uncompletable marked (`NO_CATALOG_MATCH` /
  `NO_LYRICS_SOURCE` / `NO_ARTWORK_SOURCE`); missing track → `00`
  (filename only); version noise stripped from filename only; find-only
  v1, on-device only, no hub. Spec: `docs/artifact-chain/spec/sentinel.md`.
  Slice 5 allowlist classes A1–A7 all OFF (needs Glenn's approval).
- **GGUF canonical path:** the shared GGUF folder for ALL Sovereign
  Android apps is `Documents/.Sovereign_GGUFs`
  (`/storage/emulated/0/Documents/.Sovereign_GGUFs`) — capital D.
  (Glenn once pasted a lowercase "documents"; the canonical capital-D
  path governs.) Never the storage root (root was reversed 6 Dec 2026,
  not to be re-proposed).
- **PR-M blocked:** do NOT touch `spider.py` / `updater.py`, from the
  VM or anywhere else, without Glenn's explicit call.
- **Execution-risk hard stop:** if any exec trips an execution-risk
  flag, stop that action cleanly — no retry, no route-around, no doing
  the same work through another tool — and report exactly what tripped.
- **License:** GPLv3 (`LICENSE` on main). Permissive code only with
  attribution; GPL/AGPL as clean-room specs; decompiled proprietary
  code never pasted anywhere.

## Hard invariants

1. Sentinel naming is locked. No agent re-litigates the policy, the
   separator, or the `ft.` form without Glenn's decision.
2. On-device only. No hub, no cloud sync by default. Local models load
   from the canonical GGUF store via SAF; no model download without
   SHA-256 verification (TG-1).
3. Genesis 4-line header on new files; zero comments after line 4 in
   existing files. Explicit-path git staging only — never `git add .` /
   `-A`. No force-push without asking (force-with-lease on own draft
   branches only).
4. Full code only. No TODO stubs, no placeholder implementations.
5. A claim is only as strong as the check named for it. Code review
   alone never proves runtime behavior. The laptop Flutter/Gradle/
   device gates are the acceptance authority for Dart/Kotlin code;
   CI never proves device behavior.
6. Synthetic data only in tests and fixtures. Real media never
   committed without the operator's say-so.

## Do-Not boundaries

- No direct pushes to `main`. No merging a diverged branch without a
  rebase + green CI. No force-push, ever.
- No workflow-file edits from this VM (token lacks `workflow` scope) —
  Glenn's browser/laptop route. The license-gate workflow
  (OSS5-A) is Glenn-applies; do not re-file it as buildable.
- No decompiled or proprietary code in the repo, ever. Decompiled
  output lives in clean rooms outside the repo; only behavioral specs
  cross into reports and specs.
- No auto-merge, auto-push, or auto-commit by any agent outside Glenn's
  standing auto-merge order. No agent approves its own PR, merges, or
  sends a message on Glenn's behalf.
- No decision-grade choice settled inside a PR body. Present the
  choice, wait for Glenn's nod. Open decisions live in the local-model
  work-orders spec §11 (workspace-local; see `memory.md`) — do not
  decide any of them here.
- Do not re-propose the storage-root GGUF path. Do not re-litigate
  sound areas (Sentinel policy, QA D15 one-JSON-per-run shape,
  GGUF canonical path) without new evidence.
- Do not re-audit closed items (SEC1/SEC2 CLOSED) or re-litigate
  Glenn's decisions.
