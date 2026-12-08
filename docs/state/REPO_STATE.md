# REPO_STATE — Sovereign Tagger (GhostMan612/sovereign_tagger)

Snapshot date: **8 Dec 2026**. Generated from live remote state (`gh api`,
verified 8 Dec 2026). This file supersedes the 7 Dec snapshot (main
`921aab34`) in content; PR #147's correction work landed 8 Dec (squash
`345ae41`) and `docs/REPO_STATE.md` is now on main.

Glenn is the sole merge authority for anything NOT green. Green PRs merge
per his 7 Dec 2026 ~17:17 CST auto-merge order: CI verified green on the PR
head AND the PR MERGEABLE/CLEAN, drafts marked ready first, squash-merge,
prune the branch only after confirming the merge, red stays open.

## Head

- **main:** `345ae41354ef3116e2eee4dfee0336094180ccfe` (`345ae41`)
  ("docs(knowledge-base): §3 corrections + refresh REPO_STATE to main
  dccb115 (16 handbooks merged) (#147)")
- **CI on head:** `build` success on the merged #147 head `7769ba83`.
  Main is green as of this merge.
- **Open issues (standalone):** 0 — the issues endpoint returns 1 entry,
  which is the single open PR below.

## Open PRs — 1

| PR | Branch | Title / book | Draft | Mergeable |
|----|--------|--------------|-------|-----------|
| #177 | docs/state-handoff-2026-12-07 | docs(state): live-state index + refreshed REPO_STATE + canonical artifact chain | yes | yes / clean |

Zero open code PRs. Zero open handbook PRs.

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

## Audit state

- **Audits #1–#5 and #7: NOT RECONCILED. Audit #6 (QA v1.2 delta): 0 new
  findings.** Reports live in `~/workspace/your_files/`
  (`sovereign-tagger-adversarial-audit-*.md`).
- **Audit #7 re-verification (6 Dec, head `94d604e`): NOT RECONCILED.**
  Audit #4: 4/7 majors FIXED (T4-M1, T4-M2, T4-M3, T6-M1), 3 STILL OPEN
  (T3-MAJ1, T6-M2, T6-M3); minors 12 FIXED / 2 PARTIAL / 18 STILL OPEN.
  Audit #5: 4/5 majors FIXED, T2-M1 PARTIAL (in-process rollback complete;
  process-death limb missing — `recoverRetainedJournal()` has zero
  production call sites, no boot hook); minors 5 FIXED / 3 PARTIAL / 1
  STILL OPEN. Audit #3 leftovers Q2/Q10 FIXED (#151/#159); C1–C4 still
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
- **Stream B (media wave) as planned: 0 built** — the 6 Dec flag block
  stands for the planned PRs (T3A/T3D/T3B/T3C/T6B). Wave-1/2 copies
  narrowed it as noted above; re-verification against the audit premises
  is owed.
- **7 Dec sweep TG-1..TG-10 (audited `5f90028`, pre-wave-1): 0 blocker,
  4 major, 6 minor.** Status now: TG-1 addressed by #176
  (`embedding_model.dart` now hash-verified via `gguf_integrity.dart`);
  TG-2 open (no NDK hardening / 16 KB flag); TG-3 open (T2-M1 residual —
  recovery entry point unreachable in production); TG-4 addressed (all
  handbook PRs merged 8 Dec); TG-5 open (QA D15 ledger empty —
  `docs/qa/runs/` holds only the template example); TG-6 addressed at
  BOTH locations now (`docs/state/` here and `docs/REPO_STATE.md` on main
  via #147); TG-7 open (`.blueprints/CURRENT_STATE.md` stale, last entry
  2 Dec); TG-8 open (`AGENTS.md` toolchain line stale — AGP 9.0.1/KGP
  2.3.20 vs actual 9.1.1/2.4.20); TG-9 open (ACRCloud F-Droid isolation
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
  8 Dec). Tagger placement complete 8 Dec 2026: all 18 sweep sets placed.

## Still owed (Glenn-side / laptop / device)

- Moto G legs: T2A crash/corrupt restore, T2B 1-byte-flip round-trip,
  T2C nearly-full-disk refusal, T2D golden `.sov2` on-device
  restore/decrypt, T4Q1 rotation acceptance, T4Q3 first measured run,
  T4B blur ON/OFF numbers, WebView/302/overlay checks, host gate + Moto G
  smoke for the merged PRs since 6 Dec, T7-R2 device check (ReplayGain on
  an unwritable file), P6 thread-count measurement.
- License-gate workflow application; M7 workflow patch application.
- Stream B plans (T3A/T3D/T3B/T3C/T6B) remain unbuilt as planned.
- Signing/release decisions and setup.
