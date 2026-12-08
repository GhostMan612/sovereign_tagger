# REPO_STATE — Sovereign Tagger (GhostMan612/sovereign_tagger)

Snapshot date: **8 Dec 2026**. Generated from live remote state (`gh api`).
Merge rule (Glenn, 7 Dec ~17:17 CST): all green PRs auto-merge + auto-prune —
CI verified green on the PR head AND MERGEABLE/CLEAN, drafts marked ready
first, squash-merge, prune only after confirming; red stays open.

## Head

- **main:** `dccb11578ae09f835dca5229f3a2f4946f8d8039`
  ("docs(handbooks): add Offline Backup / Restore / Encrypted Portability 10-Pack Masterbook (#146)")
- **Open issues:** 0

## Open PRs — 2, both DRAFT

| PR | Branch | What |
|----|--------|------|
| #147 | docs/knowledge-base-2026-12-06 | This PR: closeout decisions + repo state snapshot |
| #177 | docs/state-handoff-2026-12-07 | docs(state): live-state index + refreshed REPO_STATE + canonical artifact chain (snapshot at main `921aab34` — refresh owed after the handbook merges) |

Zero open code PRs. Zero open handbook PRs.

## Merged handbooks — all 16, 8 Dec 2026 (Glenn: "Place them all")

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

#144 (OSS Licensing / Compliance / SBOM 10-Pack v1.1) closed unmerged 8 Dec
2026 — its PDF is byte-identical to the OSS v1.1 PDF already on main
(blob `33448c94…` in both cases). Earlier merges: Git/CI-CD 10-Pack (#116)
and OSS v1.1 PDF + annotation (#158) were already on main before this run.

Merge history since the 6 Dec snapshot: resume run #148–#166, T7R fixes
#167–#170, REA auto-copy waves 1+2 #171–#182, splash #183, handbooks
#117 + #132–#146 (this run). Each merged only after CI green on its head
AND MERGEABLE/CLEAN, squash-merged, branch pruned after confirming.

## Audit state

- **Audit #3 (main 5ae526a): NOT RECONCILED — 9 MAJOR, 35 MINOR.** SEC1/SEC2 CLOSED.
- **Audit #2 (main f74c027, handbook lens): NOT RECONCILED** — no Drift/SQLite
  store exists (JSON + SharedPreferences only); live data-loss bugs D3/D4/D6.
  Report: `~/workspace/your_files/sovereign-tagger-adversarial-audit-2-2026-12-04.md`.
- **BLOCKED: W2-11 (Q2) + W2-16 (Q10) not built** — fetch tripped an
  execution-risk flag; needs Glenn's go-ahead. Audits #4, #5, #6 DONE —
  #4 NOT RECONCILED (7 new MAJOR / 32 MINOR, report
  `sovereign-tagger-adversarial-audit-4-2026-12-05.md`); #5 NOT RECONCILED
  (5 new MAJOR / 9 MINOR / 1 INFO, report
  `sovereign-tagger-adversarial-audit-5-2026-12-05.md`); #6 QA v1.2 delta
  DONE (0 new findings, report
  `sovereign-tagger-adversarial-audit-6-qa-v12-delta-2026-12-06.md`).
  Only W2-11/W2-16 builds remain blocked awaiting Glenn's go-ahead.
- **Audit #7 (main 94d604e): re-verification DONE 6 Dec — NOT RECONCILED.**
  Audit #4: 4/7 majors fixed, 3 still open (T3-MAJ1, T6-M2, T6-M3 —
  Stream B); audit #5: 4/5 majors fixed, 1 partial (T2-M1). 4 new MINOR
  regressions from the resume run, fixed by T7R #167–#170 (merged 6 Dec).
  Report: `~/workspace/your_files/sovereign-tagger-adversarial-audit-7-reverification-2026-12-06.md`.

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
  native `StorageBridge`, passphrase mode (PBKDF2-HMAC-SHA256 250k iters —
  below OWASP's 600k) or Keystore-locked. Gaps: no manifest/SHA-256, no
  schema-version field, no staging/rollback, media files not backed up.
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
duplicate.
