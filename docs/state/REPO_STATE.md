# REPO_STATE — Sovereign Tagger (GhostMan612/sovereign_tagger)

Snapshot date: **12 Dec 2026**, refreshed to main `d2e6cc0` (living-repo
refresh). Generated from live remote state (`gh api`, verified 12 Dec
2026). This file supersedes the 8 Dec snapshot at main `f827786`;
16 commits have landed since (REA ports #202–#208, Forge #203, download-task
wiring #210, splash revert #217, handbook re-placements #212–#214, flake
fix #215, state placement #216), and main is now `d2e6cc0`.
`docs/REPO_STATE.md` is on main and is refreshed to the same head by the
same PR as this file.

Living-repo rule (Glenn, 8 Dec 2026 ~08:21 CST, expanded ~13:57 CST): commit and
push everything so the local laptop team can git pull and see exactly where the
repo stands and pick up right where work left off — nothing essential stranded
only in ~/workspace/. Add the "life" to the repo: the fresh (or merged) artifact
chain, the fresh sovereign council chain, and the fresh (or merged) quad-found
4-part .md files (soul.md, intent.md, memory.md, brain.md), etc. EVERY push must
include audit reports and docs and stuff — everything from local must be cloned
to git (committed and pushed to the repo).

Side-chat scan 8 Dec 2026 ~14:06 CST: 27 Glenn-authored mentions across 9 chats;
first "live and self-aware repo" 6 Dec main chat; first "living repo" 7 Dec
23:38 Metro IntelliTrip — full report:
docs/state/living-repo-self-aware-scan-2026-12-08.md.

Merge rule (Glenn, 7 Dec 2026 ~17:17 CST auto-merge order): all green PRs
auto-merge + auto-prune — CI verified green on the PR head AND the PR
MERGEABLE/CLEAN, drafts marked ready first, squash-merge, prune the branch
only after confirming the merge, red stays open. (The old "Glenn is the sole
merge authority" line was superseded by that order.)

## Head

- **main:** `d2e6cc0eed1c35184d24475901896820edf7bcb2` (`d2e6cc0`)
  ("Revert \"feat(splash): custom startup splash screen, Layers 1+2 native
  + Layer 3 Flutter (HuntingDog P6 template)\" (#183) (#217)")
- **CI on head:** `build` + both Android debug legs success on `d2e6cc0`
  (verified live via `gh api` check-runs). Main is green as of this head.
- **Open issues (standalone):** 0.
- **Open PRs:** 7 drafts — #190, #218–#223 (see below).

## Open PRs — 7, DRAFT

| PR | Branch | Title / book | Draft |
|----|--------|--------------|-------|
| #190 | rea/aves-2026-12-08 | feat(photos): grid EXIF orientation (Aves port, B2) — rebased to `6b8a738`; **device gate FAILED**: the grid is already upright for all 8 EXIF codes without the wrap (provider applies orientation), so the wrap would double-correct; recommend closing | yes |
| #218 | fix/tg2-ndk-hardening | Native NDK hardening + 16 KB page-size flags (TG-2), ELF-verified | yes |
| #219 | fix/t3m5-abort-latency | In-flight abort latency + PCM-MD5 invariance tests (T3-M5) | yes |
| #220 | fix/boot-hook-path-provider | Boot documents dir via the storage bridge (no path_provider at startup) | yes |
| #221 | fix/photos-paged-load | Page the MediaStore query instead of loading the whole library | yes |
| #222 | fix/viewer-exif-double-transform | Stop re-applying EXIF orientation in the full-size viewer | yes |
| #223 | fix/library-header-overflow | Keep the Library header and play bar from overflowing | yes |

#177 merged 8 Dec (squash `ab05c2c`). Zero open handbook PRs.

Reconciliation run closed 8 Dec: #186 merged (squash `af27268`), #188 merged
(squash `f827786`), #192 merged (squash `688fef6`), #195 merged (squash
`7064be2`), #196 chain refresh merged (squash `3aed906`). Only #190 remains.

## Merged since the 7 Dec snapshot

- **REA auto-copy wave 2 DONE 7 Dec: PRs #178–#182 merged to main
  `ecf45085`** (each CI-green + MERGEABLE/CLEAN, marked ready first,
  squash-merged, branches auto-deleted): #178 whisper async jobs + VTT/LRC
  (MIT); #179 Kid3 frame map + ID3v2 version preservation + Title Case
  (MIT port); #180 Picard matching structure + cover-art queue (GPL fresh
  impl); #181 Poweramp write-status discipline (ideas-only); #182
  Phonograph 4-action staged tag-edit model for Forge (GPL fresh impl).
- **Splash #183 merged 7 Dec (squash `0138e6c`):** Layers 1+2 native
  (matrix-rain launch theme + SplashScreen API); Layer 3 pre-existing in
  `main.dart`; no logo invented, no red-light mode.
- **Handbooks DONE 8 Dec (Glenn: "Place them all"):** all 16 handbook PRs
  merged one at a time with a rebase + cumulative `docs/handbooks/README.md`
  index — #117 (`429c59fa`), #132 (`c2328c22`), #133 (`e5a9981c`),
  #134 (`53df9289`), #135 (`e7a27ba4`), #136 (`a98b625f`), #137 (`2aa48b5f`),
  #138 (`0d4896d8`), #139 (`b4f8fe80`), #140 (`c8a45cdd`), #141 (`80aaf6d7`),
  #142 (`c258951a`), #143 (`e81b4870`), #145 (`28abf657`), #146 (`dccb1157`).
  #144 closed unmerged — its OSS v1.1 PDF is byte-identical to the one
  already on main (blob `33448c94…`). All 18 sweep sets are now placed:
  2 pre-existing on main + 16 merged.
- **#147 MERGED 8 Dec (squash `345ae41`)** with the §3 corrections:
  audits #4/#5/#6 DONE, `createWriteRequest()` exists at
  `MainActivity.kt:716`, QA delta done (audit #6), PR table + head
  refreshed. `docs/REPO_STATE.md` + `docs/decisions/` are now on main.
- **Merged since the `345ae41` snapshot (this refresh):** #185 (T3-M2
  cover-art cap + T3-M6 VOICE_RECOGNITION, squash `ea6db5c`); #187
  (root `memory.md` refresh — `docs/state` live on main, squash
  `332baa5`); #191 (Kotlin & Android 4-Pack, squash `06366c8`); #193
  (Python & API 4-Pack, squash `5f40b69`); #194 (T2-M1/TG-3 boot hook +
  Settings action for the retained restore journal, squash `cf43e4b7`).
  Handbook count on main is now 20 PDFs (18 sweep sets + #191 + #193);
  the 4-file foundation (`soul.md` / `intent.md` / `memory.md` /
  `brain.md`) is on main at the repo root. Codex Brain re-check
  8 Dec ~03:20 CST: verdict NEEDS-UPDATE — 10/20 placed books carry stale
  wording (Local AI, Media/FFmpeg true-peak, QA v1.2 vs D15, API-36 gaps);
  Local AI + QA need Drive rebuilds, Media/FFmpeg needs Glenn's D2 pin.

- **Merged since the `cf43e4b7` snapshot (this refresh):** #192 (FFmpeg
  watchdog + faststart, squash `688fef6`); #195 (transcription sidecars +
  Whisper Range-resume, squash `7064be2`); #186 (CURRENT_STATE refresh
  TG-7, AGENTS toolchain TG-8, startup-time benchmark, squash `af27268`);
  #188 (llamadart GGUF fd-load, MIT, squash `f827786`); #196 (chain
  refresh — `plan/sentinel.md` restored, CHAIN.md + both REPO_STATEs
  refreshed, squash `3aed906`). Only #190 remains open (draft,
  device-gated). Living-repo placement (this PR): audits #2–#7 + sweep +
  REA reports + recon ledger + laptop handoff + workorders spec now live
  in the repo (`docs/audits/`, `docs/rea/`, `docs/state/`,
  `docs/audit-workorders/`); harness cleaned (33 dead worktrees removed,
  ~23 GB freed).

## Audit state

- **Audits #1–#5 and #7: NOT RECONCILED. Audit #6 (QA v1.2 delta): 0 new
  findings.** Reports live in `docs/audits/` (audit #1 at
  `docs/adversarial-audit-2026-12-04.md`).
- **Audit #7 re-verification (6 Dec, head `94d604e`): NOT RECONCILED.**
  Audit #4: 4/7 majors FIXED (T4-M1, T4-M2, T4-M3, T6-M1), 3 STILL OPEN
  (T3-MAJ1, T6-M2, T6-M3); minors 12 FIXED / 2 PARTIAL / 18 STILL OPEN.
  Audit #5: 4/5 majors FIXED, T2-M1 now FIXED except the by-design
  partial-recovery note — the boot-hook limb landed via #194
  (`recoverRetainedJournal()` now has production call sites: the boot hook
  in `main.dart` + a Settings recover action); the journal deliberately
  omits secrets, so journal-based recovery is partial by design; minors
  5 FIXED / 3 PARTIAL / 1 STILL OPEN. Audit #3 leftovers Q2/Q10 FIXED (#151/#159); C1–C4 still
  open (workflow-gated).
- **T7R fixes DONE 6 Dec ~23:21 CST: all 4 audit #7 regressions merged
  (#167 T7R1, #168 T7R2, #169 T7R3, #170 T7R4).** Main `94d604e` →
  `5f90028`. Audit #7 verdict remains NOT RECONCILED overall.
- **REA pass 1 + pass 2 DONE 7 Dec (read-only, nothing copied).** Pass 1:
  top 10 (Seal #1, Picard #2, Kid3 #3). Pass 2: all 12 deep-passed;
  Poweramp decompiled from the official trial APK into a clean room
  outside any repo (`~/workspace/rea-cleanrooms/sovereign-tagger/poweramp/`,
  apktool complete, jadx partial — OOM at 60%).
- **REA auto-copy wave 1 DONE 7 Dec: PRs #171–#176 merged to main
  `921aab34`** (each CI-green + MERGEABLE/CLEAN, marked ready first,
  squash-merged, branches auto-deleted): #171 YTDLnis component
  orchestrator + fail-closed SHA-256 (GPL fresh impl); #172 NewPipe typed
  bot-wall taxonomy (GPL fresh impl); #173 Seedvault failure taxonomy +
  sampled integrity (Apache-2.0); #174 Seal download timeouts + rollback
  (GPL fresh impl); #175 Beets weighted Distance matcher + no-match
  discipline for GhostBrain (MIT port); #176 llama gguf-hash per-tensor
  integrity + Q4_K_M + TG-1 (MIT re-implementation). TG-1's pinned hashes
  re-verified live against ModelScope.
- **REA auto-copy wave 2 DONE 7 Dec: PRs #178–#182 merged to main
  `ecf45085`** — see "Merged since the 7 Dec snapshot" above. Wave 2
  narrowed Stream B further: **T6-M3's job wrapper landed via #178**
  (async transcription jobs); the Audio D1 engine migration remains
  Glenn's decision. **T3-MAJ1 (no central ThumbnailRepository) still
  open** — #180's Picard cover-art queue is related infrastructure, not
  a closure. **T6-M2 read-timeout limb landed via #174**; total-deadline
  hardening and the pCloud limb remain.
- **Stream B (media wave) as planned: now partially built** — #185 merged
  (T3-M2 cover-art cap, T3-M6 VOICE_RECOGNITION); #192 merged (T3-M4 +
  T6-m3 watchdog, T3-M1 faststart, squash `688fef6`); #190 open draft
  (EXIF orientation, Aves port, device-gated). T3-MAJ1 (central
  ThumbnailRepository) still open — blocked on Glenn's D1/D2 call. The
  6 Dec flag block no longer stands for these rows; re-verification
  against the audit premises is owed (no new audit run yet against
  `f827786`).
- **7 Dec sweep TG-1..TG-10 (audited `5f90028`, pre-wave-1): 0 blocker,
  4 major, 6 minor.** Status now: TG-1 addressed by #176
  (`embedding_model.dart` now hash-verified via `gguf_integrity.dart`);
  TG-2 open (no NDK hardening / 16 KB flag); TG-3 addressed by #194
  (T2-M1 boot hook + Settings action); TG-4 addressed (all handbook PRs
  merged 8 Dec); TG-5 open (QA D15 ledger empty — `docs/qa/runs/` holds
  only the template example); TG-6 addressed at BOTH locations now
  (`docs/state/` here and `docs/REPO_STATE.md` on main via #147); TG-7 /
  TG-8 addressed by #186 (merged `af27268`: CURRENT_STATE refresh +
  AGENTS toolchain correction + startup-time benchmark); TG-9 open (ACRCloud F-Droid isolation
  is doc-only — no `productFlavors`, proprietary binaries ship in every
  build, evaluation-license terms not recorded); TG-10 open (FFmpegKit
  hook SHA verification silently skips when no digest is published).
  **Sweep staleness note:** the sweep's "Already covered" audit #5 list
  is stale — T2-m1 (PBKDF2 250k) was fixed by #157 (raised to 600k),
  T2-m3/T2-m4/T2-m5 by #160/#161 (timestamped exports, free-space
  preflight, golden fixtures); and its T4-M3/T6-M1 "still open" listing
  conflicts with audit #7, which records them FIXED — re-verification
  owed. Audit #7 + the merge ledger govern, not the sweep's carried list.

## Open decisions (Glenn's call)

- **Sentinel slice-5 allowlist A1–A7** — all OFF (draft in
  `docs/artifact-chain/spec/sentinel-slice5.md`); needs Glenn's approval.
- **Audio D1** — Whisper migration: stay FFmpegKit filter + FP32 base.en
  vs whisper.cpp Q5_1. F2 owed: Tagger's pinned FP32 SHA doesn't match
  upstream's F16 base.en — re-verify before any migration leg.
- **D1 monetize / C9** — Flutter Play Billing; no keystore exists; release
  signing is env-gated on `SOVEREIGN_KEYSTORE`, falls back to debug.
- **Mutagen keep-or-drop; S15 FLAG_SECURE scope; C4 SHA-vs-tag; C9
  release practice; Gradle D1 (`libs.versions.toml`); Play Billing D2
  signing route / D3 release workflow order; Sensors D3 B2 path.**
- **Dart/Flutter D1–D6** (go_router/Riverpod, Drift/PR-N, HeavyOpGuard,
  Pigeon, native splash, secure storage); **Git/CI-CD D1–D7**;
  **Local AI D6/D10** (incl. unrun llama-bench); **Offline Doc D7**;
  **CV D7 / Multimedia D1 B2**; **OSS D3, D11-a/b, D12-a–d**;
  **Multimedia D2/D5/D6**; **Backup D-T2-1–D-T2-6** (D2D posture, KDF
  choice, media bundling, free-space number, staging scope, golden
  fixtures); **QA-D12/D13/D14/D16**.
- **SEC4-C pCloud PKCE and SEC4-D biometric gate** — gated on Glenn's call.
- **T3A D1/D2 and T3B/T3C D3/D5/D7** — Stream B decision queue.
- **#149 OSS5-A is PARTIAL — the license-gate workflow file never
  landed.** Gate designed/coded/tested/policy-documented but unwired: no
  SBOM, no Trivy run, no artifact. Closing it needs Glenn applying the
  workflow file (token lacks `workflow` scope). T7R4 is dormant until it
  lands.
- **M7 workflow patch** — unpushed at
  `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` (636 bytes);
  needs Glenn's browser/laptop for the same workflow-scope reason.

## Standing rules

- **GGUF canonical (Glenn, 6 Dec ~22:13 CST, re-confirmed 7 Dec ~16:52
  CST for every repo): the shared GGUF folder for ALL Sovereign Android
  apps is `Documents/.Sovereign_GGUFs` —
  `/storage/emulated/0/Documents/.Sovereign_GGUFs`, reached via SAF —
  never the storage root.** The root location was reversed on 6 Dec and
  is not to be re-proposed. New GGUF-loading work adopts the shared-store
  spec (`~/workspace/shared-gguf-store/SPEC.md`) + the Documents path
  from the start.
- **Sentinel naming policy LOCKED (Glenn, 11 Nov 2026):**
  `TT - Album Artist · Title.ext` (U+00B7); Title Case, small words
  lowercase unless first; feat as `ft. X & Y` at end of TITLE and ARTIST,
  ALBUM_ARTIST main artist only; TITLE/ARTIST/ALBUM_ARTIST/ALBUM/TRACK/
  YEAR/GENRE/ARTWORK/LYRICS all must-have, uncompletable marked
  (`NO_CATALOG_MATCH` / `NO_LYRICS_SOURCE` / `NO_ARTWORK_SOURCE`);
  missing track → `00` (filename only); version noise stripped from
  filename only; find-only v1, on-device only, no hub. Spec:
  `docs/artifact-chain/spec/sentinel.md`.
- **QA D15 DECIDED (Glenn, 6 Dec 2026):** one JSON file per run at
  `docs/qa/runs/<date>_<sha>.json`; status
  `pass | fail | flaky | quarantined`.
- **BLOCKED: PR-M — do NOT touch `spider.py` or `updater.py`.**

## Live catches / repo facts (corrected vs the 6 Dec snapshot)

- Tagger **has full backup/restore** (`vault_backup.dart` +
  `_backupAll`/`_restoreAll`): 4 stores + settings/EQ/queue, AES-256-GCM
  via native `StorageBridge`, passphrase mode (PBKDF2-HMAC-SHA256 **600k**
  iters since #157 — the 250k line in the old snapshot is stale) or
  Keystore-locked; staged/validate-then-apply restore with rollback,
  manifest + schema versioning (backup wave #150/#157/#160/#161).
  Gaps that remain: media files not backed up (T2-m2), D2D posture
  unanswered (D-T2-1).
- Tagger ships FFmpegKit `full+gpl`, consistent with its GPLv3-by-design
  license. **FFmpegKit 0.6.2 is the maintained akashskypatel fork**
  (FFmpeg 9.0.1), not the retired arthenica upstream.
- `createWriteRequest()` **exists** at `MainActivity.kt:716` — the old
  snapshot's zero-hits claim was wrong. `loadPhotoThumbnail` and
  `loadArtwork` have different fallback/rotation/MMR behavior; do not
  collapse them. `ExifOrientation.kt` exists.
- `targetSdk` resolves to 36 (Flutter 3.47.7); compileSdk 36, AGP 9.1.1,
  KGP 2.4.20, minSdk 26. Flutter 3.47.7 exists on this VM
  (`~/workspace/flutter-sdk/flutter/bin/flutter`); CI remains the
  adjudicator, especially for goldens/device behavior.
- GitHub token lacks `workflow` scope — workflow edits need Glenn's
  browser/laptop.
- **Masterbook program closed 6 Dec 2026** — 60 sets across 13 repos,
  zero book-sized Matrix gaps left. Decisions:
  `docs/decisions/masterbook-closeout-2026-12-06.md` (on main since #147,
  8 Dec). Tagger placement complete 8 Dec 2026: all 18 sweep sets placed;
  Kotlin (#191) + Python (#193) placed after — 20 handbook PDFs on main.
  Codex Brain re-check 8 Dec ~03:20 CST: NEEDS-UPDATE, 10/20 stale
  (Local AI, Media/FFmpeg, QA v1.2, API-36 gaps); fixes held for Drive
  rebuilds / Glenn's D2 pin.

## Still owed (Glenn-side / laptop / device)

- Moto G legs: T2A crash/corrupt restore, T2B 1-byte-flip round-trip,
  T2C nearly-full-disk refusal, T2D golden `.sov2` on-device
  restore/decrypt, T4Q1 rotation acceptance, T4Q3 first measured run,
  T4B blur ON/OFF numbers, WebView/302/overlay checks, host gate + Moto G
  smoke for the merged PRs since 6 Dec, T7-R2 device check (ReplayGain on
  an unwritable file), P6 thread-count measurement.
- License-gate workflow application; M7 workflow patch application.
- Stream B plans (T3A/T3D/T3B/T3C/T6B) remain partly unbuilt — #185 +
  #192 merged, #190 open draft (device-gated); T3-MAJ1 still blocked on
  Glenn's D1/D2 call.
- #190 Moto G EXIF 6/8 device check — blocks its merge (double-correction
  unknown); if double-correction is confirmed, a fix is needed first.
- Chain-consistency check script — `CHAIN.md` prescribes one ("run before
  any merge") but none exists in the repo or workspace; building it is
  laptop/decision work.
- 4 retained `t7r*-fix` worktrees — uncommitted content is byte-identical
  to main (merged via #167–#170); keep as audit trail or delete (Glenn's
  call).
- Signing/release decisions and setup.
