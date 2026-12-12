# REPO_STATE — Sovereign Tagger (GhostMan612/sovereign_tagger)

Snapshot date: **12 Dec 2026**, refreshed to main `d2e6cc0` (living-repo
refresh, 12 Dec 2026). Generated from live remote state (`gh api`).
Merge rule (Glenn, 7 Dec ~17:17 CST): all green PRs auto-merge + auto-prune —
CI verified green on the PR head AND MERGEABLE/CLEAN, drafts marked ready
first, squash-merge, prune only after confirming; red stays open.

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

## Head

- **main:** `d2e6cc0eed1c35184d24475901896820edf7bcb2`
  ("Revert \"feat(splash): custom startup splash screen, Layers 1+2 native + Layer 3 Flutter (HuntingDog P6 template)\" (#183) (#217)")
- **CI on head:** `build` + both Android debug legs success on `d2e6cc0`
  (verified live via `gh api` check-runs).
- **Open issues:** 0
- **Open PRs:** 7 drafts — #190, #218–#223 (see below).

## Open PRs — 7, DRAFT

| PR | Branch | What |
|----|--------|------|
| #190 | rea/aves-2026-12-08 | feat(photos): grid EXIF orientation (Aves port, B2) — rebased to `6b8a738`; **device gate FAILED** (the grid is already upright for all 8 codes; the wrap would double-correct) — recommend closing |
| #218 | fix/tg2-ndk-hardening | NDK hardening + 16 KB page-size flags (TG-2); ELF-verified |
| #219 | fix/t3m5-abort-latency | In-flight abort latency (<500 ms) + PCM-MD5 invariance tests (T3-M5) |
| #220 | fix/boot-hook-path-provider | Documents dir via the storage bridge, no path_provider at startup |
| #221 | fix/photos-paged-load | Page the MediaStore query instead of loading the whole library |
| #222 | fix/viewer-exif-double-transform | Stop re-applying EXIF orientation in the full-size viewer |
| #223 | fix/library-header-overflow | Library header/play-bar overflow fix |

## Latest delta (12 Dec 2026, main `d2e6cc0`)

Since the 8 Dec snapshot, 16 commits landed: REA ports #202–#208, Forge year
rule #203, download-task wiring #210, splash revert #217, handbook
re-placements #212–#214, flake fix #215, state placement #216.

Device evidence from the 10–12 Dec local audit session (Moto G, Android 16):
- Grid displays all 8 EXIF codes upright with no app-side transform, so
  `ContentResolver.loadThumbnail` already applies EXIF orientation (#190 gate failed).
- Full-size viewer double-corrected mirrored codes 2/4 and mis-rendered 5/7
  (fixed in #222).
- Library header/play-bar Row overflowed (409 px at 2× text scale; stripes seen
  on device) and is fixed in #223, confirmed by a 12-frame on-device burst with
  zero stripe pixels.
- The app can ANR while loading the full Photos library (pre-existing; #221
  pages the payload). Boot previously spun in path_provider/jni on this device;
  #220 removes it from the startup path.

#147 merged 8 Dec (squash `345ae41`); #177 merged 8 Dec (squash `ab05c2c`).
Zero open handbook PRs. 20 handbook PDFs on main (see below).

Reconciliation run closed 8 Dec: #186 merged (squash `af27268`), #188 merged
(squash `f827786`), #192 merged (squash `688fef6`), #195 merged (squash
`7064be2`), #196 chain refresh merged (squash `3aed906`). Only #190 remains.

## Merged handbooks — all 16 sweep sets + 2 packs, 8 Dec 2026 (Glenn: "Place them all")

| PR | Book | Squash merge |
|----|------|--------------|
| #117 | Testing / QA 10-Pack (v1.2 Patched) + Media/FFmpeg book | `429c59fa783c530dbd996577f7c25d4578bd6403` |
| #132 | Performance Profiling 10-Pack | `c2328c2258aa8a7aa71063ebbd76f56a1d0dbb42` |
| #133 | MCP Servers & Agent Orchestration 10-Pack | `e5a9981c97af98bb9c9cfb3dba9c5005abe2cd0e` |
| #134 | Android Gradle KTS / NDK / 16 KB 10-Pack | `53df92897a241bc1aeedcc7984352c15ac03c825` |
| #135 | Android Audio / Oboe / Whisper 10-Pack | `e7a27ba45748f8e62c737863c930a03cc46736b9` |
| #136 | Android Sensors / GNSS / CameraX 10-Pack | `a98b625f24a7d3b3f6ea82eeecb90232ce9b6f6a` |
| #137 | Android Graphics 10-Pack | `2aa48b5fb9257bf3770fbef2bf5df9b1244f37b7` |
| #138 | Dart / Flutter 10-Pack | `0d4896d893cbbb70f778c19dc850e33ea5bcf7ab` |
| #139 | Android Security Hardening 10-Pack | `b4f8fe80336495ea8af2ba77936d5f6e463a9cc7` |
| #140 | Local AI 10-Pack | `c8a45cdddf80f69fa73432eec982334fd1a46e91` |
| #141 | Play Billing & Store Release 10-Pack | `80aaf6d7b86da39f6badec570dd580e96408e586` |
| #142 | Offline Document Publishing 10-Pack | `c258951ae8a2a583f68ac7cf6ab54621e30a9468` |
| #143 | CV / OCR / Drone 10-Pack (v1.1 Patched) | `e81b4870c9437b0e9e0af7b0730dd3333c929a84` |
| #145 | Multimedia / MediaStore / FFmpeg / Whisper 10-Pack | `28abf657d8ab36fcd42f129422bb7496fcfe7b6b` |
| #146 | Offline Backup / Restore 10-Pack | `dccb11578ae09f835dca5229f3a2f4946f8d8039` |
| #191 | Kotlin & Android 4-Pack | `06366c84421c8c0a173783574e9a1657b1078807` |
| #193 | Python & API 4-Pack | `5f40b69c6cc6f68fb0ea4b3d21385e422f369718` |

#144 (OSS Licensing / Compliance / SBOM 10-Pack v1.1) closed unmerged 8 Dec
2026 — its PDF is byte-identical to the OSS v1.1 PDF already on main
(blob `33448c94…` in both cases). Earlier merges: Git/CI-CD 10-Pack (#116)
and OSS v1.1 PDF + annotation (#158) were already on main before this run.

Merge history since the 6 Dec snapshot: resume run #148–#166, T7R fixes
#167–#170, REA auto-copy waves 1+2 #171–#182, splash #183, handbooks
#117 + #132–#146 (this run), #147 closeout, #177 state handoff, recon #185
(T3-M2/T3-M6) + #187 (root memory.md refresh) + #194 (T2-M1/TG-3 boot hook),
handbooks #191 (Kotlin) + #193 (Python), recon closeout #192 (FFmpeg
watchdog/faststart, `688fef6`) + #195 (transcription sidecars + Whisper
Range-resume, `7064be2`) + #186 (CURRENT_STATE refresh TG-7, AGENTS
toolchain TG-8, startup benchmark, `af27268`) + #188 (llamadart GGUF
fd-load, `f827786`), chain refresh #196 (`3aed906`). Each merged only after
CI green on its head AND MERGEABLE/CLEAN, squash-merged, branch pruned
after confirming.

## Audit state

- **Audit #3 (main 5ae526a): NOT RECONCILED — 9 MAJOR, 35 MINOR.** SEC1/SEC2 CLOSED.
- **Audit #2 (main f74c027, handbook lens): NOT RECONCILED** — no Drift/SQLite
  store exists (JSON + SharedPreferences only); live data-loss bugs D3/D4/D6.
  Report: `docs/audits/adversarial-audit-2-2026-12-04.md`.
- **W2-11 (Q2) + W2-16 (Q10) FIXED** — #151 (workbench filter-chain builder
  tests, Q2) and #159 (find.byKey migration, Q10), both merged 6 Dec; audit
  #7 records Q2/Q10 FIXED. The old "not built / needs Glenn's go-ahead"
  line was stale. Audits #4, #5, #6 DONE —
  #4 NOT RECONCILED (7 new MAJOR / 32 MINOR, report
  `docs/audits/adversarial-audit-4-2026-12-05.md`); #5 NOT RECONCILED
  (5 new MAJOR / 9 MINOR / 1 INFO, report
  `docs/audits/adversarial-audit-5-2026-12-05.md`); #6 QA v1.2 delta
  DONE (0 new findings, report
  `docs/audits/adversarial-audit-6-qa-v12-delta-2026-12-06.md`).
- **Audit #7 (main 94d604e): re-verification DONE 6 Dec — NOT RECONCILED.**
  Audit #4: 4/7 majors fixed, 3 still open (T3-MAJ1, T6-M2, T6-M3 —
  Stream B); audit #5: 4/5 majors fixed, 1 partial (T2-M1). 4 new MINOR
  regressions from the resume run, fixed by T7R #167–#170 (merged 6 Dec).
  Report: `docs/audits/adversarial-audit-7-reverification-2026-12-06.md`;
  track reports: `docs/audits/audit-7/track-reports/`.
- **Reconciliation run DONE 8 Dec:** #185 (T3-M2/T3-M6), #187 (root
  memory.md refresh), #194 (T2-M1/TG-3 boot hook), #192 (FFmpeg watchdog),
  #195 (transcription), #186 (CURRENT_STATE/TG-7/TG-8/benchmark), #188
  (llamadart), #196 (chain refresh) all merged; #190 is the only open draft
  (device-gated). Ledger: `docs/state/reconciliation-ledger-2026-12-08.md`
  (76 rows, NOT RECONCILED overall). Audit #7 verdict remains NOT
  RECONCILED overall; no new audit run yet against main `f827786`.
  TG-7/TG-8 addressed by #186; TG-3 addressed by #194.

## Open decisions (Glenn's call)

- **B1 shape** — reframed by the Audio book correction.
- **M1 assign-vs-delete.**
- **PR-N Drift vault vs smaller JSON path.**
- **PR-L migration window.**
- **Flutter D1** — which Flutter apps, if any, to monetize (gates C9).
- **QA D15** — settled 6 Dec 2026: one JSON file per run at
  `docs/qa/runs/<date>_<sha>.json`, status `pass | fail | flaky | quarantined`
  (see `docs/decisions/masterbook-closeout-2026-12-06.md`).
- **M7 workflow patch** — unpushed, at
  `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch`; needs Glenn's
  browser/laptop (VM token cannot touch `.github/workflows/*`).
- **Sentinel naming policy is LOCKED.**

## Live catches / repo facts

- Tagger **already has full backup/restore** (`vault_backup.dart` +
  `_backupAll`/`_restoreAll`): 4 stores + settings/EQ/queue, AES-256-GCM via
  native `StorageBridge`, passphrase mode (PBKDF2-HMAC-SHA256 **600k iters
  since #157** — the 250k line in the old snapshot was stale) or
  Keystore-locked; staged/validate-then-apply restore with rollback,
  manifest + schema versioning (#150/#157/#160/#161). Remaining gap: media
  files not backed up (T2-m2 bundling limb open, D-T2-3 Glenn's call).
- Tagger ships FFmpegKit `full+gpl`, consistent with its GPLv3-by-design license.
- Two raw `loadThumbnail` sites (`StorageBridge.kt:356` photo, `:512` artwork);
  photo path has rotation but no MMR, artwork path has MMR but no rotation.
- `MediaStore.createWriteRequest` EXISTS at `MainActivity.kt:716` inside a
  write-grant flow (API 30+ gated, `startIntentSenderForResult` `REQ_WRITE`,
  pre-R fallback via recoverable queue); verified in audits #4 and #5 — the
  "zero hits" claim was the Multimedia notes' C-M2 error. Legacy
  `android.media.ExifInterface` still imported (`ExifOrientation.kt:8`,
  `StorageBridge.kt:16`) vs AndroidX 1.4.2.
- Wave 5: QA v1.2 placed on PR #117 (rebased head `dee2f7ae`,
  squash-merged `429c59fa`); QA delta track done (audit #6, 0 new
  findings). LexiForge's FLV-P1 / QVV-P2 fixes are LexiForge-only, not Tagger.

## Masterbook program

Closed 6 Dec 2026 — 60 sets across 13 repos, zero book-sized Matrix gaps left.
Decisions: `docs/decisions/masterbook-closeout-2026-12-06.md`.
Tagger placement complete 8 Dec 2026: all 18 sweep sets placed (2
pre-existing on main + 16 merged this run); #144 closed as a byte-identical
duplicate; Kotlin & Android 4-Pack (#191) + Python & API 4-Pack (#193) placed
8 Dec — 20 handbook PDFs on main. Codex Brain re-check 8 Dec ~03:20 CST:
verdict NEEDS-UPDATE, NEED-NEW none — 10/20 placed books carry stale wording
(Local AI 11434/768-dim/n_threads=4, Media/FFmpeg true-peak −1 vs −1.5 with
the D2 pin still Glenn's call, QA v1.2 vs D15 + coverage floor as blocking
gate, Gradle/Sensors/API-36 gaps); Local AI + QA need Drive rebuilds, so the
fixes are held, not placed. SQL & SQLite does NOT belong; Android Background
Work still Glenn's undecided call.

## Living-repo placement (8 Dec 2026)

Audits #2–#7, the audit #7 track reports, the 7 Dec sweep, and the REA
pass-1/pass-2 reports + auto-copy run log now live in this repo:
`docs/audits/` (index: `docs/audits/README.md`) and `docs/rea/` (index:
`docs/rea/README.md`). Audit #1 was already on main at
`docs/adversarial-audit-2026-12-04.md`. The recon ledger lives at
`docs/state/reconciliation-ledger-2026-12-08.md`; the laptop handoff at
`docs/state/laptop-handoff-2026-12-08.md` (snapshot written 8 Dec 04:00
CST — main has since advanced, see the Head section above); the
local-model workorders spec at
`docs/audit-workorders/local-model-workorders-2026-12-06.md` (§0 updated
to main `f827786`).

## Harness + worktree state (8 Dec 2026)

- Local worktree harness cleaned: 33 dead worktrees removed (~23 GB
  freed); the main clone stays frozen at `5f90028` (no fetch — the
  API/tarball route is the working pattern); 4 `t7r*-fix` worktrees
  retained deliberately — their uncommitted content is byte-identical to
  main (merged via #167–#170), so nothing is lost and nothing is owed
  except the decision to keep or delete them (Glenn's call).
- Recon worktrees (`recon-2026-12-08/wt-*`): 8 checked, all duplicates of
  merged content except one comment rewording in `wt-docsbench`'s
  `test/benchmark_test.dart` (9-line comment vs the merged 6-line
  comment, identical code — the merged version is canonical; the 9-line
  text is preserved verbatim in the ledger addendum). No archive branch
  was created for a comment rewording.
- No chain-consistency check script exists (`CHAIN.md` prescribes one —
  "run before any merge"); building it is laptop/decision work.
- `.blueprints/SESSION_HANDOFF.md` + `CURRENT_STATE.md` were refreshed
  with dated 8 Dec 2026 entries by this placement (main `f827786`,
  #190 only open PR).
