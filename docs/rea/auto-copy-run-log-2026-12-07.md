# REA pass-2 auto-copy run — coordinator log

Base: main `5f90028` (verified live 2026-12-07). Local clone main was `94d604e` but
`origin/main` is `5f90028` with objects local — no fetch needed; 6 wave-1 worktrees
created cleanly off `5f90028`, no flag trip. Pristine tarball base at `base/`.

## Wave 1 (differentiators first)

| # | Item | Worker | Status |
|---|---|---|---|
| REA-C1 | Beets Distance matcher + no-match discipline → GhostBrain (MIT port) | first worker ERRORED (runtime DB write admission timeout, no work done; worktree verified pristine); replacement 4dd032e8 | **PR #175 MERGED 7 Dec ~18:12 CST** — squash `a4aae07b`, main `41de2e9e` → `a4aae07b`; branch `rea-copy/beets-distance` auto-deleted by GitHub on merge (verified 404). Coordinator verified hunk-by-hunk + independent `flutter analyze` (No issues found, 3 touched files) and `flutter test` (40/40). |
| REA-C2 | llama.cpp gguf-hash integrity + Q4_K_M (MIT) | 0fcef10a | **PR #176 MERGED 7 Dec ~18:14 CST** — squash `921aab34`, main `a4aae07b` → `921aab34`; branch `rea-copy/llama-gguf-integrity` auto-deleted by GitHub on merge (verified 404). First head `8bc9aeea` was CONFLICTING (dirty); branch rebased onto main `41de2e9e` via the API route (`rebase_branch.py`, commit `dc2d6fab`); PR diff only the 4 llama files. Coordinator verified hunk-by-hunk + independent `flutter analyze` (No issues found) and `flutter test` (26/26). |
| REA-C3 | NewPipe typed bot-wall taxonomy → bridge.py (GPL fresh impl) | ede127a4 | running |
| REA-C4 | YTDLnis component orchestrator + SHA-256 (GPL fresh impl) | 3d25cb75 | **PR #171 MERGED 7 Dec ~17:24 CST** — squash `6bdf51af`, main `5f90028` → `6bdf51af`; branch `rea-copy/ytdlnis-components` auto-deleted by GitHub on merge (verified 404) |
| REA-C3 | NewPipe typed bot-wall taxonomy → bridge.py (GPL fresh impl) | ede127a4 | **PR #172 MERGED 7 Dec ~17:27 CST** — squash `76bfb089`, main `6bdf51af` → `76bfb089`; branch `rea-copy/newpipe-botwall-taxonomy` auto-deleted by GitHub on merge (verified 404); coordinator re-ran `flutter analyze` in the worktree: 7 issues, all info-level pre-existing in untouched files (media_forensics, voice_input, tab_workbench, 3 test files), zero in touched files — worker's claim confirmed. Dart tests unrun under `flutter test` on this VM (contention stall); DartVM direct check 13/13 + CI adjudicates. |
| REA-C5 | Seal download timeouts + rollback (GPL fresh impl) | 8c874c9a | **PR #174 MERGED 7 Dec ~17:40 CST** — squash `41de2e9e`, main `9887756b` → `41de2e9e`; branch `rea-copy/seal-timeouts` auto-deleted by GitHub on merge (verified 404). Coordinator verified hunk-by-hunk + independent `flutter analyze` (No issues found, 5 touched files) and `flutter test` (8/8: 6 new + 2 Whisper download). |
| REA-C6 | Seedvault failure taxonomy + sampled integrity (Apache-2.0) | first worker ERRORED (same DB timeout, no work done; worktree verified pristine); replacement c8f7515a | **PR #173 MERGED 7 Dec ~17:30 CST** — squash `9887756b`, main `76bfb089` → `9887756b`; branch `rea-copy/seedvault-backup` auto-deleted by GitHub on merge (verified 404) |

## PR #171 — REA-C4 YTDLnis component orchestrator (VERIFIED + OPEN)

- Branch `rea-copy/ytdlnis-components`, API commit `5165c25b4f2af8cda10784435bbd464ee204bb1f`
  (local worktree commit `e8d40dc` — same content, API commit is the PR head).
- Files: `android/app/src/main/python/sovereign_yt/component_orchestrator.py` (+665, new),
  `test/python/test_component_orchestrator.py` (+395, new). Additive only, 0 deletions.
- Hunk-by-hunk review by coordinator: resolution (pin/auto/tie/stale-drop), SHA-256
  install (64-hex gate, default verified TLS, streaming hash, mismatch → VerificationError,
  previous copy untouched, zip-slip containment, atomic rename + backup restore), rollback,
  env builder (bin/ first, LD_LIBRARY_PATH, PYTHONHOME, SSL_CERT_FILE passthrough, caller
  env not mutated), process registry (remove-then-destroy, SIGTERM→SIGKILL), redaction
  (Bearer pass first — real ordering bug caught in testing), `status()` seam. No YTDLnis
  source pasted (fresh Python, no YTDLnis identifiers); no `--no-check-certificates`,
  no CERT_NONE, no PO minting, no sync-delete, no `--parse-metadata`, no Sentinel writes.
- Tests: Python suite re-run by coordinator in the worktree: **170 tests OK**
  (137 baseline + 33 new, 51s). `flutter analyze` not run (no Dart touched).
- PR state at open: OPEN, draft, head `5165c25`, MERGEABLE, mergeState UNSTABLE —
  CI in progress (build + Android debug arm64/x64). CI outcome pending; re-check at
  run end.
- AGENTS.md note: repo says "no comments except the Genesis header"; module carries
  docstrings + the required spec credit. Python side already carries docstrings
  (`bridge.py` has them), so this follows existing Python-side practice — not an open
  question, recorded here.
- Follow-up observation (not a blocker): `install_downloaded` timeout=60 is a per-read
  socket timeout (urllib), not a total deadline — a trickling stream could stall past
  60s. Worth a total-deadline hardening later.

## Tooling

- `push_pr.py` (generic API-route pusher: blobs → tree → commit → ref → draft PR,
  tree verified with `?recursive=1`). LESSON: the `git/commits` API endpoint 404s on
  short SHAs — script now resolves the base to the full 40-char SHA first.
- Payload dirs: `~/workspace/push-pr-*/` (tempfile under ~/workspace, not /tmp).

## GGUF path correction (parent, 7 Dec ~16:58 CST — Glenn-confirmed ~16:52 CST)

- Canonical shared GGUF folder for ALL Sovereign Android apps is
  Documents/.Sovereign_GGUFs (`/storage/emulated/0/Documents/.Sovereign_GGUFs`),
  via SAF, NEVER the storage root. The root path was reversed 6 Dec, not to be
  re-proposed. My original brief wrongly stated the root path; the pass-2 report
  header carried the same stale path (parent corrected it + recorded the standing
  rule in the local-model spec §0).
- Spec: ~/workspace/shared-gguf-store/SPEC.md (D2 location, D4 SHA-256 before first
  load, D6 downloads into shared folder only + 2× free-space gate, D7 models.json).
- Verified: Tagger code at 5f90028 contains NO "Sovereign_GGUFs" string in lib/ or
  android/ — no store path constant exists to correct in code.
- Correction sent to the two running workers that could touch a GGUF path: llama
  (REA-C2, TG-1/gguf-hash) and Seal (REA-C5, EmbeddingGemma download path). Beets +
  Seedvault do not touch GGUF paths. Wave-2 briefs will carry the Documents path
  (whisper worker: ggml ≠ GGUF per F14). I will also catch any root path in my
  hunk-by-hunk review before opening PRs.

## Wave 2 (to dispatch after wave-1 handoffs land)

Phonograph 4-action Forge model, Picard matching structure, Kid3 frame table,
Poweramp status-code/model discipline (spec-only input — clean room never opened),
whisper.cpp non-D1 items judged strictly (likely spec-only; Audio D1 excluded).

## PR #173 — REA-C6 Seedvault failure taxonomy + sampled integrity (VERIFIED + OPEN)

- Branch `rea-copy/seedvault-backup`, API commit `9051a8fcec1c9c28df75dc08d5c8aae6b6a32852` (local `8dab17f`), draft, MERGEABLE, CI in progress at open (3 checks queued: build, Android debug x64/arm64). PR body: `pr-body-seedvault.md`.
- 6 files, +880/−66: `lib/core/backup_status.dart` (new, 333 lines — taxonomy + `checkVaultBackupIntegrity`), `test/backup_status_test.dart` (new, 17 tests), `lib/core/vault_backup.dart` (failure state + restore outcomes + `_restoreOneStore`), `lib/core/vault_rollback.dart` (`storeOutcomes`), `lib/screens/settings_screen.dart` (per-store lines + VERIFY BACKUP 25% button + `_pickAndDecryptBackup` extraction), `LICENSES.md` (§2 Seedvault row).
- Coordinator verified hunk-by-hunk: taxonomy remap (WAS_STOPPED deliberately omitted — no cancel path), checker semantics (percent sample, worker pool, per-mille progress, fail on bad chunk/byte-count mismatch), `_restoreOneStore` refactor (behavior preserved except deliberate change: non-string payload now CORRUPT instead of silently skipped), `_pickAndDecryptBackup` extraction verbatim (passphrase-cancel path equivalent), mounted guards throughout `_verifyBackupFile`, `_vaultStoreLabel` alias still used at 3 sites (not dead code).
- License re-verified live by coordinator via `gh api`: `Metadata.kt` SPDX 2020 Calyx Institute Apache-2.0; `Checker.kt` SPDX 2024 Calyx Institute Apache-2.0 — matches the SPDX header in the new file. No Seedvault code pasted (adaptation/reimplementation).
- Worker logs read directly: analyze 7 pre-existing infos only, 0 errors in touched files; flutter test 51/51 (17 new + 10 vault_backup + 24 settings_restore incl. T2D golden fixtures). Worker's two failed execs in the record: one is the first analyze run (20,296 errors, no `.dart_tool/` — explained, fixed by `flutter pub get`, re-run clean); the other is unexplained (unknown status) with no impact on the verified deliverable.
- Design note (in PR body): mutual import `vault_backup.dart` ↔ `backup_status.dart` — analyzer clean; alternative is moving store-key constants.
- Spec-only from C6: retention policies (needs a backup-set registry + scan/prune pass; D-T2 numbers Glenn's call); SAF/WebDAV/USB backend abstraction; BIP39 mnemonic seed shape not copied.

## GGUF path correction (parent, 7 Dec ~16:58 CST — Glenn-confirmed ~16:52 CST)

- Canonical shared GGUF folder for ALL Sovereign Android apps is Documents/.Sovereign_GGUFs (`/storage/emulated/0/Documents/.Sovereign_GGUFs`), via SAF, NEVER the storage root. Root was reversed 6 Dec, not to be re-proposed. The original brief wrongly stated the root path; the pass-2 report header carried the same stale path (parent corrected it + recorded the standing rule in the local-model spec §0).
- Spec: ~/workspace/shared-gguf-store/SPEC.md (D2 location, D4 SHA-256 before first load, D6 downloads into shared folder only + 2× free-space gate, D7 models.json).
- Verified: Tagger code at 5f90028 contains NO "Sovereign_GGUFs" string in lib/ or android/ — no store path constant exists to correct in code.
- Correction sent to the two running workers that could touch a GGUF path: llama (REA-C2, TG-1/gguf-hash) and Seal (REA-C5, EmbeddingGemma download path). Beets + Seedvault do not touch GGUF paths. Wave-2 briefs will carry the Documents path (whisper worker: ggml ≠ GGUF per F14). The hunk-by-hunk review before opening PRs is a second net for any root path.

## Merges under the auto-merge order (Glenn, 7 Dec ~17:17 CST)

Standing order: ALL green PRs authorized for auto-merge + auto-prune. Green = CI verified green on the PR head AND MERGEABLE/CLEAN (never on "no run yet", never on a stale green). Green drafts marked ready first (`gh pr ready`), then squash-merge, confirm, then prune as a separate step. Red stays open.

- **PR #171 (REA-C4 YTDLnis)** — re-verified live green on head `5165c25b` (3/3 SUCCESS) + CLEAN; marked ready; squash-merged `6bdf51afd7906d765e4a3dee5f1ed438078fd5a0` (parent `5f90028`); confirmed merged=true/closed; branch `rea-copy/ytdlnis-components` auto-deleted by GitHub on merge (my DELETE returned 422 "Reference does not exist"; GET branch 404 — prune outcome confirmed, not executed by me).
- **PR #172 (REA-C3 NewPipe)** — re-verified live green on head `c86088f8` (3/3 SUCCESS) + CLEAN; marked ready — mergeable went transiently `unknown` right after the #171 merge (GitHub recomputing against the moved main); waited, re-checked CLEAN, then squash-merged `76bfb0896242348ed69b50ef5b2cef75bdace5a3` (parent `6bdf51af`); confirmed merged=true/closed; branch `rea-copy/newpipe-botwall-taxonomy` auto-deleted by GitHub on merge (verified 404).
- **PR #173 (REA-C6 Seedvault)** — re-verified live green on head `9051a8fc` (3/3 SUCCESS) + CLEAN; marked ready; squash-merged `9887756bb5b880fc02bd5173a73117c99da90819` (parent `76bfb089`); confirmed merged=true/closed; branch `rea-copy/seedvault-backup` auto-deleted by GitHub on merge (verified 404).
- **Main now: `9887756b`** (`5f90028` → `6bdf51af` → `76bfb089` → `9887756b`). All three merges are squash (single-parent) as required.
- Lesson: after each merge, the next PR's mergeable state goes `unknown` briefly while GitHub recomputes against the moved main — always re-check before merging; never merge on `unknown`.
- Lesson: this repo auto-deletes head branches on merge — the prune step becomes a verification (GET branch → 404) rather than a DELETE. Still done as a separate step after confirming the merge, never chained.

## PR #174 — REA-C5 Seal download timeouts + rollback (VERIFIED + OPEN, CI pending)

- Branch `rea-copy/seal-timeouts`, API commit `3ffef75e20a27ae2511cb90f2283857ec014f756` (local `9594e26`), draft, MERGEABLE, CI in progress at open (3 checks in_progress). PR body: `pr-body-seal.md`. Base `5f90028` (worktree branched before the #171/#172/#173 merges; no file overlap with those merges, still MERGEABLE).
- 5 files, +548/−26: `lib/core/model_download.dart` (new, 44 lines — `ModelDownloadTimeouts`: 30 s request + 30 s read timeouts), `lib/core/whisper_model.dart`, `lib/core/whistle_model.dart`, `lib/core/embedding_model.dart` (same two wrappers in each; existing connect timeouts untouched: Whisper 20 s, Whistle 25 s, Embedding 30 s), `test/model_download_timeout_test.dart` (new, 6 tests).
- Coordinator verified hunk-by-hunk: timeouts wrap redirect-resolution + chunk loops only; `.part` deletion confirmed in all three catch paths (Whisper 109/114, Whistle 111/116, Embedding 411/418); `_downloadSingleFile` is the single download path every EmbeddingGemma mirror flows through (one call site); test hooks reset in tearDown; zero `Sovereign_GGUFs`/`storage/emulated` strings in the diff; Whistle bundle short-circuit caveat recorded honestly in the PR body.
- Coordinator's independent run (background session, ~19 min): `flutter analyze --no-pub` on the 5 touched files — **No issues found!** (89.8 s); `flutter test` on the two test files — **8/8 passed** (6 new + 2 Whisper download), exit 0. Worker's claims confirmed.
- Worker record notes: one `process.poll` result `subprocess.oom_killed` (wrapper process OOM-killed after the test binary printed "All tests passed!"; flutter run exited 0) and one exec with unknown status — no impact on the verified deliverable.
- Spec-only from C5: unbounded version check (fixed, not copied — Tagger has no version-check call), swapped V2 error textIds, stale-map-entry registry bug, temp-dir deletion on failure, SponsorUtil PAT, cookie-harvest deviations. Stream B overlap noted (planned PR-T3C also targets T6-M2; this PR is additive, no Stream B files touched).
- **Merge pending:** merges only when CI is verified green on head `3ffef75e` + MERGEABLE/CLEAN, per the auto-merge order. Do NOT merge on "in progress".
- **MERGED 7 Dec ~17:40 CST** — CI re-check after a 4-min wait: head `3ffef75e`, mergeable=true, mergeable_state=clean, 3/3 SUCCESS; marked ready; squash-merged `41de2e9eba8469788252b49d2e83191faecd0d6e` (parent `9887756b`); confirmed merged=true/closed; branch `rea-copy/seal-timeouts` auto-deleted by GitHub on merge (verified 404). Main now `41de2e9e`.

## PR #175 — REA-C1 Beets Distance matcher + no-match discipline (VERIFIED + OPEN, CI pending)

- Branch `rea-copy/beets-distance`, API commit `9e4969ddfbf3231137466dfe91c7fe73f376a111` (local `1c9d14c`), draft, MERGEABLE, CI in progress at open (3 checks in_progress). PR body: `pr-body-beets.md`. Base `5f90028` (no file overlap with the #171–#174 merges; no forward-port needed).
- 4 files, +1904/−0: `lib/services/ghost_matcher.dart` (new, 1,177 lines — weighted Distance, music-aware string distance, pure-Dart Hungarian, Recommendation tiers, 3-layer no-match discipline), `test/ghost_matcher_test.dart` (new, 693 lines, 40 tests), `lib/services/ghost_brain.dart` (+33, additive seam only), `LICENSES.md` (+1 row, anchored after LyricsGenius — no shared anchor with the Seedvault/llama rows).
- Coordinator verified hunk-by-hunk (full 1,177-line module read): weights/thresholds match Beets defaults; Hungarian is standard Kuhn-Munkres with dummy-cost rectangular padding; recommendation logic matches `_recommendation`; no-match prompt sets match `choose_candidate`; `NO_CATALOG_MATCH` pinned by test to `SentinelUncompletableReason.noCatalogMatch`.
- License re-verified live by coordinator via `gh api`: repo `license.spdx_id: MIT`, master HEAD `34723d89499a067a3956295efafd34ebfbd820d1` (2026-12-07T13:34:04Z), LICENSE head "The MIT License / Copyright (c) 2010-2016 Adrian Sampson". Full MIT text in the file header + LICENSES.md §2 row.
- Coordinator's independent run (background session, ~10 min): `flutter analyze --no-pub` on the 3 touched files — **No issues found!** (38.7 s); `flutter test` on the new test file — **40/40 passed**, exit 0. Worker's claims confirmed.
- Worker's recorded failures (3 execs): one exitCode 2 + one unknown-status + one exitCode 1 — consistent with the reported first-run bundle download / tool-dispatch timeout / own wrong test threshold (corrected, then 40/40). No execution-risk flag tripped.
- Spec-only from C1: threshold calibration (Beets' 0.04/0.25 are MusicBrainz-tuned; recalibration vs Tagger's on-device sources is open, flagged in the file header); template engine not ported (shape only, per brief; Sentinel naming untouched).
- **Merge pending:** merges only when CI is verified green on head `9e4969dd` + MERGEABLE/CLEAN, per the auto-merge order.

## PR #176 — REA-C2 llama gguf-hash integrity + Q4_K_M (VERIFIED + OPEN, CI pending)

- Branch `rea-copy/llama-gguf-integrity`, API commit `dc2d6fab391748c7cfb3abab43e6addf14b477be` (rebased head; local commits `0f17953` + forward-port `b9fc04d` + fix `e30efa9`), draft, MERGEABLE, CI in progress on the rebased head (3 checks in_progress). PR body: `pr-body-llama.md` (updated post-rebase).
- 4 files in the PR diff: `lib/core/gguf_integrity.dart` (new, 734 lines), `test/gguf_integrity_test.dart` (new, 669 lines, 20 tests), `lib/core/embedding_model.dart` (TG-1 wiring), `LICENSES.md` (attribution + full MIT text).
- Coordinator verified hunk-by-hunk (full 734-line module read): parser checklist, endian check mirrors upstream exactly, BigInt overflow-checked sizes, fail-closed exceptions, per-tensor manifest, split-file validation, Q4_K_M default 15, n_ctx contract. License re-verified live via `gh api` (MIT, ggml authors, commit `8b8662c3707c` 2026-12-07T18:29:34Z). **Both TG-1 pins independently re-verified live against the ModelScope mirror API**: model 179,131,736 B / `37115e…92bc5`, tokenizer 4,683,319 B / `d6daa5…438c7` — exact match.
- Coordinator's independent run: `flutter analyze --no-pub` on the touched files — **No issues found!**; `flutter test` on the new + neighbour files — **26/26 passed** (20 new + 4 model_digest + 2 whisper_download), exit 0. Worker's claims confirmed.
- **Forward-port incident (coordinator's):** the first forward-port carried the Seal call sites but not the new `lib/core/model_download.dart` file itself, so analyze failed with 4 issues (`uri_does_not_exist` + undefined `ModelDownloadTimeouts` + cascade). Fixed by fetching the file verbatim from main (byte-identical to the Seal copy), commit `e30efa9`; analyze clean after.
- **Rebase:** first PR head `8bc9aeea` (base `5f90028`) was CONFLICTING (dirty) — both sides had added an import after `path_provider` and a §2 LICENSES row, which diff3 cannot auto-merge (verified with a local `git merge-file` simulation: exactly those 2 conflicts; LICENSES.md merged clean after the row-position fix). Branch rebased onto current main `41de2e9e` via the new API-route `rebase_branch.py` (blobs → tree → commit → ref force-update, commit `dc2d6fab`); PR diff now only the 4 llama files; `model_download.dart` (identical in both) drops out of the diff. No `git fetch` used. The script is reusable for any later copy branch that needs rebasing past merged siblings.
- Spec-only from C2: no GGUF engine/JNI/downloader/`models.json` (D5/D6/D7 are the future loader's job); seq512/seq1024 pinning; thread-count measurement (P6) needs a Moto G leg.
- **Merge pending:** merges only when CI is verified green on head `dc2d6fab` + MERGEABLE/CLEAN, per the auto-merge order.

## Wave 1 COMPLETE — all 6 copies merged (main now `921aab34`)

- **PR #175 (REA-C1 Beets)** — CI re-check: head `9e4969dd`, mergeable=true, CLEAN, 3/3 SUCCESS; marked ready; squash-merged `a4aae07ba1a596ab7b5457a9448a7316dc6f8510` (parent `41de2e9e`); confirmed merged=true/closed; branch `rea-copy/beets-distance` auto-deleted by GitHub on merge (verified 404).
- **PR #176 (REA-C2 llama)** — CI re-check: head `dc2d6fab`, mergeable=true, CLEAN, 3/3 SUCCESS; marked ready (mergeable stayed CLEAN after the #175 merge — no `unknown` transient this time); squash-merged `921aab347e7bb196a358aa6c81dd774528ce37a4` (parent `a4aae07b`); confirmed merged=true/closed; branch `rea-copy/llama-gguf-integrity` auto-deleted by GitHub on merge (verified 404).
- **Main now: `921aab34`** (`5f90028` → `6bdf51af` → `76bfb089` → `9887756b` → `41de2e9e` → `a4aae07b` → `921aab34`). All six merges squash (single-parent), all branches auto-deleted + verified 404.

## EXECUTION-RISK FLAG — wave-2 dispatch BLOCKED (7 Dec ~18:15 CST)

- **What tripped:** the coordinator's exec `cat ~/workspace/tagger-prs/rea-copy-2026-12-07/wt-llama/.git; ls ~/workspace/tagger-prs/rea-copy-2026-12-07/base/ | head; git -C ~/workspace/tagger-prs/rea-copy-2026-12-07/wt-llama rev-parse --git-common-dir` — run to locate which repo owns the worktrees before attempting a fetch for wave-2 bases. The result failed an execution-risk check (system notice). The action was stopped cleanly: no retry, no route-around, no further git commands in the repo/worktrees in this turn. **No fetch was attempted.**
- **Consequence:** wave 2 (Phonograph C7, Picard C8, Kid3 C9, Poweramp C10, whisper C11) is NOT dispatched. Its 5 worktrees need `git worktree add` off current main `921aab34`, and the local clone's origin/main is still `5f90028` — the new main objects are not local. Dispatch needs either (a) Glenn's explicit go-ahead on the flagged git action (fetch / worktree creation), or (b) the laptop route, or (c) a coordinator decision to build wave 2 off the stale `5f90028` base with API-route rebases at PR time (the `rebase_branch.py` tool is proven, but a tree-level rebase is blind to same-file divergence — each wave-2 worker's files would need a hand-checked forward-port against main first, as was done for llama).
- Wave-1 state is fully recorded above and in the completion handoff; nothing in wave 1 is blocked by this flag.

## Wave 2 (dispatched 7 Dec ~18:25 CST on Glenn's go-ahead for the flagged git step)

- Fetch: `git fetch origin main` in `~/workspace/tagger-prs/sentinel-slice3/repo` — origin/main `5f90028..921aab34` (`921aab347e7bb196a358aa6c81dd774528ce37a4`), no flag trip. Main checkout untouched (detached HEAD `5f90028`).
- Worktree-path incident (coordinator's): `git -C $R worktree add ./wt-*` resolved the relative paths against the repo (git -C changes dir first), so all 5 wave-2 worktrees landed at `~/workspace/tagger-prs/sentinel-slice3/repo/wt-{phonograph,picard,kid3,poweramp,whisper}` instead of the rea-copy dir. Verified live via `worktree list`. NOT moved (worktree move is a new git action outside the go-ahead; flag is trigger-happy around worktree paths). Workers re-briefed with corrected paths.
- C7 first worker (6a477324): tripped the execution-risk flag on `cat wt-llama/.git` + `git -C wt-llama rev-parse HEAD` + `git -C wt-llama cat-file -t ...` (discovery pattern, run on its own initiative — the brief said worktrees already existed). Stopped cleanly, no work done. Lesson recorded: never `cat <worktree>/.git`, never `git -C <worktree>` discovery; cd into the worktree and run plain git there.
- Restart drain (~19:40 CST): Picard (86a9ae62), Kid3 (60b10b48), Poweramp (584fef88), Phonograph replacement (7f754d4d) all errored with "restart drain in progress; rejecting new submission" mid-test-run. Resume refused (terminal); replacements spawned (Phonograph 2nd replacement f5d8e0f5, Picard fe58deec, Kid3 12bf99cb, Poweramp 25a30252). Verified before re-dispatch: no wave-2 PRs existed, all 5 branches clean at `921aab3` with no local commits — nothing lost remotely.
- C11 first worker (fdf96439): blocked only by the wrong path, but delivered a strict judgment (`whisper-judgment-2026-12-07.md`) — T6-M3 job wrapper + VTT/LRC buildable; thread pinning, word-timestamps, decoding knobs, migration-shaped spec-only. Replacement (87ca018f) built from the judgment.

## PR #178 — REA-C11 whisper async jobs + VTT/LRC (MERGED 7 Dec ~20:14 CST)

- Branch `rea-copy/whisper-jobs`, API commit `39617b5a` (local `9a1e503`), draft, base `921aab34`. 7 files +596/−0: `lib/core/transcription_job.dart` (new), `lib/core/srt_format.dart` (new), `lib/core/speech_to_text.dart` (+80: `startTranscription` + `_runJob` + `isCancelled` seam), `LICENSES.md` (+2: §2 row + §4.2 design lineage, whisper.cpp MIT), `test/transcription_job_test.dart`, `test/srt_format_test.dart`, `test/whisper_jobs_test.dart` (new).
- Coordinator verified hunk-by-hunk: job-handle guards (monotonic progress, cancel-once, settle-once); SRT parser (CRLF, bare-number lyrics kept, malformed skipped); VTT/LRC outputs match tests exactly; `srtToPlainText` cleaning regexes identical to `_cleanCueText`; delete-after-read matches existing `transcribe()` pattern (lines 191/257); `isCancelled` seam optional (existing callers unaffected); no whisper.cpp source copied; no GGUF paths, no spider.py/updater.py, no workflow/handbook/#147/Stream B files.
- Coordinator independent run: `flutter analyze --no-pub` on the 3 touched files — **No issues found!** (25.7 s). Independent `flutter test` run killed after 5+ min under VM contention (4 other wave-2 workers testing concurrently) — CI is the adjudicator; worker's 26/26 + code review + CI green accepted.
- Merge: CI 3/3 SUCCESS on head `39617b5` + MERGEABLE/CLEAN; marked ready; squash-merged `d16500d` (parent `921aab34`); confirmed merged=true/closed; main now `d16500d`. Branch `rea-copy/whisper-jobs` auto-deleted by GitHub on merge (verified 404) — prune satisfied.
- Spec-only from C11: thread pinning, word-timestamps, decoding knobs, all migration-shaped items (Q5_1, ggml handling, engine replacement, Silero VAD), filter-native `format=json` (separate decision). Audio D1 stays Glenn's; F2 still owed.

## PR #179 — REA-C9 Kid3 frame mapping + ID3v2 version preservation + Title Case (MERGED 7 Dec ~20:27 CST)

- Branch `rea-copy/kid3-frames`, API commit `f3f2921c` (local `f534afa`), draft, base `921aab34`. 9 files +1159/−0: `lib/core/frame_map.dart` (new, 657 lines — 49-row unified table), `lib/core/title_case.dart` (new, 148 lines — direct MIT port of `toTitleCase()` from `TitleCase.qml`), `lib/core/tag_io.dart` (+17: `id3v2VersionKey` + `setDefaultId3v2Version(3|4)` with validation), `Id3Tagger.kt` (+48: `id3v2VersionOf` 2/3/4, `defaultId3v2Version` 3 + setter, preservation in `writeTags`, `ID3V2_VERSION` in `readTags`), `MainActivity.kt` (+5: `setDefaultId3v2Version` on the `id3` channel), `LICENSES.md` (+1 row), `test/frame_map_test.dart` (12), `test/title_case_test.dart` (14), `test/tag_io_version_test.dart` (4).
- Replacement worker (12bf99cb) continued from the drained predecessor's complete uncommitted work after re-verifying it hunk-by-hunk; two fixes of its own: missing `import org.jaudiotagger.tag.id3.ID3v24Tag` in `Id3Tagger.kt` (would have failed Kotlin compilation in CI) + 2 `prefer_interpolation_to_compose_strings` infos in `title_case.dart`.
- Coordinator verified hunk-by-hunk: MIT claim verified LIVE from the QML blob itself (`344f3ac6` at master `4796d9c`): file is LGPLv3, but the `toTitleCase()` function carries its own MIT attribution (Gruber original / Resig port / "License: https://www.opensource.org/licenses/mit-license.php", adapted by Fleisch) — MIT notice reproduced in full in the port; small-words list, punct class, split/acronym/word regexes, versus/possessive/particles/acronyms post-steps all match the QML line-for-line; the ONE deviation (`feat` dropped from the lowercasing list) is documented and Sentinel-correct. All 49 frame-map rows read (Title→Work incl. TIT1→Work vs Picard GRP1, IPLS Arranger/Performer collision flagged lossy, v2.4-only set exactly {Encoding Time, Mood, Release Date, Subtitle}, Matroska /50 suffixes, TXXX descriptions, Picture METADATA_BLOCK_PICTURE + COVERART-read note); header honestly records per-column verification status (Vorbis fully verified; ID3/MP4 verified for Sentinel rows + tables; ASF/RIFF table-heads only; Matroska partial — "confirm before relying on it for writes"). `Id3Tagger.kt` preservation logic sound (default consulted only when no ID3v2 tag exists; `TagOptionSingleton` process-global caveat documented); `setDefaultId3v2Version` validates 3|4 on both sides. No GGUF paths (grep-verified), no spider.py/updater.py, no workflow/handbook/#147/Stream B files.
- Coordinator independent run: `flutter analyze --no-pub` on the 3 touched Dart files — **No issues found!** (8.6 s). Independent `flutter test` run killed after 5+ min under VM contention (other wave-2 workers testing concurrently) — CI is the adjudicator; worker's 30/30 + code review + CI green accepted. Kotlin behaviour (existing tag keeps version; new tags take default) cannot run on this VM (no Android SDK) — CI adjudicates, flagged honestly in the PR body.
- Merge: CI 3/3 SUCCESS on head `f3f2921c` + MERGEABLE/CLEAN (clean even after the #178 merge — no LICENSES.md conflict); marked ready; squash-merged `2a8d02b` (parent `d16500d`); confirmed merged=true/closed; main now `2a8d02b`. Branch `rea-copy/kid3-frames` auto-deleted by GitHub on merge (verified 404) — prune satisfied. Scratch `kid3-titlecase-verify.qml` deleted (live blob re-verifiable via gh api).
- Spec-only from C9: YEAR-only field gap (Sentinel YEAR derived from Date; full-date-in-TDRC vs year-only is Glenn's call); v2.3↔v2.4 conversion commands (lossy, user-initiated; preservation is the prerequisite); kid3-cli JSON protocol (future automation/MCP surface); PictureFrame / cover-art policy (128 KB cap explicitly not adopted); Android port storage handling (not copied in any form). Decisions flagged for Glenn in the PR body: default ID3v2 version proposed v2.3 (changeable via setter, no code change); YEAR storage open; Matroska column handbook-only — confirm against source before relying on it for writes.

## PR #180 — REA-C8 Picard matching structure + cover-art queue + date-part extraction (MERGED 7 Dec ~20:36 CST)

- Branch `rea-copy/picard-matching`, API commit `c9b86cd7` (local `2a7a2b9`), draft, base `921aab34`. 8 files +1773/−1: `lib/services/cover_art_queue.dart` (new, 535 lines — provider queue + image list, CAA 250/500/1200 ladder, exclude-wins type gate; pure selection, no I/O), `lib/core/sentinel_date.dart` (new, 88 lines — `$year()`/`$month()`/`$day()`, four-digit-validated), `lib/services/ghost_matcher.dart` (+317 — tri-state `ghostDecideBestMatch` floor 0.75/margin 0.02, length score + mismatch penalty, same-title discriminator, PICARD-3527/3537 `ghostChangeConfidence`), `lib/core/sentinel_policy.dart` (+6/−1 — full-date YEAR extracts its year instead of MISSING_YEAR), 3 new test files, `LICENSES.md` (+1 Picard row, GPL-2.0-or-later).
- Replacement worker (fe58deec) continued from the drained predecessor's complete uncommitted work after re-verifying it hunk-by-hunk; fixed 3 test bugs of its own (zero-length ramp case, 0.3 float equality → closeTo, embedded-fixture source mismatch — implementation correct in all three).
- Coordinator verified hunk-by-hunk: CAA fallback ladder order (biggest-first ≤ desired, full size never in ladder); queue short-circuit + type-less skip + min-size filter; `toBeSavedToFiles` previous-image rescue; `splitDate` order mapping + 4-digit year validation; YEAR extraction preserves non-date years unchanged; all `ghostChangeConfidence` weight keys exist in `GhostMatcherDefaults.weights` with exactly the fallback values (fallbacks never trigger); `lengthSeconds`/`durationMs` fields exist; no duplication of wave-1's Beets matcher (only `ghostStringDistance` reused); LICENSES.md row + per-file headers, no Picard source pasted. Spec-only: AcoustID flow, plugin seam, eval harness, titlecase (SentinelPolicy already covers it), feat canonicalisation (Picard has none).
- Coordinator independent run: `flutter analyze --no-pub` on the 7 touched files — **No issues found!** (18.6 s). Independent `flutter test --concurrency=1` on the 3 new test files + 2 neighbours — **114/114 passed, exit 0** (66 new + 48 neighbours), confirming the worker's counts exactly. No GGUF paths, no spider.py/updater.py, no workflow/handbook/#147/Stream B files.
- Merge: CI 3/3 SUCCESS on head `c9b86cd7` + MERGEABLE/CLEAN; `gh pr ready` (the REST `ready_for_review` endpoint 404s under `gh api` — use `gh pr ready`); squash-merged `f69c5a2c99ba38bee096a3d912c8b3ef0f0f0a53` (parent `2a8d02b`); confirmed merged=true/closed; main now `f69c5a2c`. Branch `rea-copy/picard-matching` auto-deleted by GitHub on merge (verified 404) — prune satisfied.

## PR #181 — REA-C10 Poweramp status-code / model discipline (ideas-only) (MERGED 7 Dec ~20:40 CST)

- Branch `rea-copy/poweramp-status`, API commit `2ca116a4` (local `2ee01ab`), draft, base `921aab34`. 11 files +1165/−24: `android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt` (+15/−4 — `writeTags` returns `Int`: 0 OK / 1 refused / 2 partial; commit failure now returns WRITE_REFUSED directly), `lib/core/tag_io.dart` (+48/−5 — `writeWithStatus` + `checkWriteable`; `write()` kept as bool wrapper for existing callers), `lib/tabs/tab_forge.dart` (+13/−2 — `_save` branches on status), `lib/tabs/tab_workbench.dart` (+14/−11 — ReplayGain writer routes through `TagIO`, no more inline channel call), `lib/core/tag_write_status.dart` (new), `lib/core/tag_model.dart` (new, 268 lines), `lib/core/tag_split_prefs.dart` (new, 134 lines), 3 new test files + `test/workbench_replaygain_write_test.dart` (+51/−2).
- Replacement worker (25a30252) continued from the drained predecessor's complete uncommitted work after re-verifying it hunk-by-hunk; caught + fixed one real bug (`checkWriteable` returned "file does not exist" for a directory named `*.mp3` — now a distinct "not writeable" outcome; suite re-run green).
- Coordinator verified hunk-by-hunk: `MainActivity.kt` id3 handler needs no change (`runAsync` passes the Int through — verified at MainActivity.kt:289); `fromNative` int 0/1/2 + legacy bool mapping; `checkWriteable` (extension allowlist via pre-existing `canWrite`, missing file, directory-as-file, append probe — channel never invoked when not writeable); Forge/Workbench "TAGS WRITTEN ✓" only reachable on success; `TagModel` (presence bitmask, packed disc*1000+track, 2-digit-year rule with 10000 sentinel, PNG IHDR / JPEG SOF bounds-only decode, ReplayGain round-trip in extras) and `TagSplitter` (exceptions guarded with NUL tokens, `&`/`,` excluded from artist separators) read in full. Caveat, stated plainly in the PR body: `TagModel`/`TagSplitter` are new library surface with round-trip tests but **no production call site yet** — no existing consumer to rewire without inventing a feature; the wired half is the P1/P2 status discipline. No LICENSES.md row (nothing copied from a licensed source — behavioral ideas only, clean room never opened). Spec-only: ReplayGain verification (zero Java-side trace), EQ native parametric, services split, MANAGE_EXTERNAL_STORAGE posture (counterexample, not copied), aggressive auto-scan defaults. No GGUF/root strings in diff (grep-verified).
- Coordinator independent run: `flutter analyze --no-pub` on the 11 touched files — **1 info, pre-existing** (`use_build_context_synchronously`, `tab_workbench.dart:2810`, untouched EQ-preset code); zero in touched/new code. Independent `flutter test --concurrency=1` on the 4 test files — **64/64 passed, exit 0**, confirming the worker's counts exactly. Kotlin compile checked by CI only (no Android SDK on this VM).
- Merge: CI 3/3 SUCCESS on head `2ca116a4` + MERGEABLE/CLEAN (mergeable went transiently `unknown` right after the #180 merge — waited 60 s, re-checked CLEAN, per the wave-1 #172 precedent); marked ready via `gh pr ready`; squash-merged `d96ec4f1e2fbb75bd6fb4991a349d7c14312ae25` (parent `f69c5a2c`); confirmed merged=true/closed; main now `d96ec4f1`. Branch `rea-copy/poweramp-status` auto-deleted by GitHub on merge (verified 404) — prune satisfied.

## PR #182 — REA-C7 Phonograph Plus 4-action staged tag-edit model for Forge (MERGED 7 Dec ~20:59 CST)

- Branch `rea-copy/phonograph-forge`, first head API commit `031cb79b` (local `16ba4f4`), draft, base `921aab34`. 4 files +1147/−11: `lib/core/forge_edit.dart` (new, 739 lines — 4 typed actions with merge dedup, validate-then-execute, one `TagIO.write` per file + re-read/verify, per-file results, batch agree-or-blank + all-files gate, staged diff preview), `lib/tabs/tab_forge.dart` (+30/−11 — `_save` builds staged actions, diff-preview confirm-to-save, writes via `ForgeEditExecutor.applyToFile`, mismatch SAVE ANYWAY, refused WARN line), `test/forge_edit_test.dart` (new, 26 tests), `LICENSES.md` (+1 Phonograph Plus row, GPL-3.0).
- Worker (f5d8e0f5, 2nd replacement): 26/26 new tests + 34/34 neighbours (60/60); analyze clean. First combined run OOM-killed under VM contention; retries passed.
- Coordinator verified hunk-by-hunk: merge dedup, validation vocabulary (NoChange normalisation incl. numeric + YEAR-first-4, unknown-key refusal, image byte validation JPEG/PNG magic, alreadyExisted), delta map (deletes as empty values per the AGENTS.md tagging law), expectedAfter + verifyApplied (TagIO.verify + explicit delete/artwork/ReplayGain checks, deduped), applyToFile (one write, no-write short-circuit, refused-only path, batch all-files gate, no rollback pretence), buildActions (form-vs-snapshot derivation, upsert semantics), diffPreview/renderDiff; track6 verdicts match (P6 REUSABLE, P8 ordinal mapping NOT copied, P9 confirm flow, P10 agree-or-blank + all-files gate); GPL-3.0 same as Tagger, no source pasted; no GGUF paths, no spider.py/updater.py, no workflow/handbook/#147/Stream B files.
- **CONFLICT + coordinator rebase:** first head was CONFLICTING/DIRTY — `tab_forge.dart` collided with PR #181 (merged first, same `_save` block). Hand-resolved in the worktree: executor `_save` supersedes #181's `_save` block; `tag_write_status.dart` import dropped (unused in tab_forge after the replacement); `LICENSES.md` hand-merged (Picard/whisper/Kid3 rows kept, Phonograph row after Seedvault — wholesale replay would have deleted them). Rebased onto main `d96ec4f1` via `rebase_branch.py` (API route, tree verified ?recursive=1, 555 entries); new head `4d7581f2`. Verified on the new head: LICENSES has all 4 rows; fix present; PR diff 4 files (LICENSES +1, forge_edit +765, tab_forge +30/−22, test +435); PR body updated on GitHub.
- **Coordinator fix (partial-status interaction):** the executor's default writer used `TagIO.write` (bool), collapsing a partial native commit (status 2) to false — Forge would have reported "Nothing Was Saved" when some fields did commit, undoing #181's granularity. Default path now calls `TagIO.writeWithStatus`: success → read-back as before; partial → read-back too (verify names the failed fields → `appliedWithMismatch`); only notWriteable/refused/channelError fail, with the status detail. Injected bool writer seam unchanged. Two new tests: native status 2 → `appliedWithMismatch` (never `failed`); missing file → `failed` with pre-check detail, channel never called. (Worktree verification needed main's post-#181 `tag_io.dart`/`tag_write_status.dart` copied in for local runs only — those files are NOT in the rebase payload; main's versions stand.)
- Coordinator independent run on the rebased state: `flutter analyze --no-pub` on the 5 touched files — **No issues found!** (50.9 s). Independent `flutter test --concurrency=1` on `forge_edit_test.dart` + 2 neighbours — **62/62 passed, exit 0** (28 forge_edit incl. 2 new + 34 neighbours). Kotlin untouched (no Kotlin in this PR); native channel untouched.
- Merge: CI 3/3 SUCCESS on rebased head `4d7581f2` + MERGEABLE/CLEAN; marked ready via `gh pr ready`; squash-merged `ecf4508597a93f060d7a73a78a02799e76944401` (parent `d96ec4f1`); confirmed merged=true/closed; main now `ecf45085`. Branch `rea-copy/phonograph-forge` auto-deleted by GitHub on merge (verified 404) — prune satisfied.
- Spec-only from C7: MediaStore-as-list-index + observer + rescan (P1–P4), WELL_KNOWN curated field list as UI pattern (P8, Forge `_fieldSpec` already serves it), queue snapshot/undo shape (P11), ReplayGain/EQ prior art (P13/P14 — Phonograph Plus has none).

## Wave 2 COMPLETE — all 5 copies merged (main now `ecf45085`)

- **PR #178 (C11 whisper)** — squash `d16500d` (main `921aab34` → `d16500d`).
- **PR #179 (C9 Kid3)** — squash `2a8d02b` (main `d16500d` → `2a8d02b`).
- **PR #180 (C8 Picard)** — squash `f69c5a2c` (main `2a8d02b` → `f69c5a2c`).
- **PR #181 (C10 Poweramp)** — squash `d96ec4f1` (main `f69c5a2c` → `d96ec4f1`).
- **PR #182 (C7 Phonograph)** — squash `ecf45085` (main `d96ec4f1` → `ecf45085`, rebased head `4d7581f2`).
- All five squash merges, all five branches auto-deleted by GitHub on merge + verified 404. Zero open code PRs remain (18 open: #177 state handoff + #147 + 16 handbook PRs). Wave-1 + wave-2 total: 11 REA copies merged, main `5f90028` → `ecf45085`.
