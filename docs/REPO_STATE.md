# REPO_STATE — Sovereign Tagger (GhostMan612/sovereign_tagger)

Snapshot date: **6 Dec 2026**. Generated from live remote state (`gh api`).
Glenn is the sole merge authority; all PRs below are drafts unless noted.

## Head

- **main:** `de0942a1d1649406f1f33e3c303c8f5c097dcf12`
  ("test(audit3): Whisper download flow widget test via injectable seam (Q4) (#131)")
- **Open issues:** 0

## Open PRs — 16, all DRAFT handbooks

| PR | Branch | Book |
|----|--------|------|
| #116 | docs/handbooks-git-cicd-2026-12-04 | Git / CI-CD 10-Pack |
| #117 | docs/handbooks-ffmpeg-qa-2026-12-04 | Testing / QA 10-Pack (v1.2 Patched) — shares branch with Media/FFmpeg book |
| #132 | docs/handbooks-performance-profiling-2026-12-04 | Performance Profiling 10-Pack |
| #133 | docs/handbooks-mcp-servers-2026-12-04 | MCP Servers & Agent Orchestration 10-Pack |
| #134 | docs/handbooks-gradle-ndk-16kb-2026-12-04 | Android Gradle KTS / NDK / 16 KB 10-Pack |
| #135 | docs/handbooks-audio-oboe-whisper-2026-12-04 | Android Audio / Oboe / Whisper 10-Pack |
| #136 | docs/handbooks-sensors-gnss-camerax-2026-12-04 | Android Sensors / GNSS / CameraX 10-Pack |
| #137 | docs/handbooks-android-graphics-10pack-2026-12-04 | Android Graphics 10-Pack |
| #138 | docs/handbooks-dart-flutter-10pack-2026-12-04 | Dart / Flutter 10-Pack |
| #139 | docs/handbooks-android-sec-10pack-2026-12-04 | Android Security Hardening 10-Pack |
| #140 | docs/handbooks-local-ai-10pack-2026-12-04 | Local AI 10-Pack |
| #141 | docs/handbooks-play-billing-release-10pack-2026-12-04 | Play Billing & Store Release 10-Pack |
| #142 | docs/handbooks-offline-document-publishing-10pack-2026-12-04 | Offline Document Publishing 10-Pack |
| #143 | docs/handbooks-cv-ocr-drone-10pack-2026-12-04 | CV / OCR / Drone 10-Pack (v1.1 Patched) |
| #144 | docs/handbooks-oss-licensing-compliance-sbom-10pack-2026-12-04 | OSS Licensing / Compliance / SBOM 10-Pack (v1.1 Patched) |
| #145 | docs/handbooks-multimedia-mediastore-ffmpeg-whisper-10pack-2026-12-04 | Multimedia / MediaStore / FFmpeg / Whisper 10-Pack |
| #146 | docs/handbooks-offline-backup-restore-10pack-2026-12-05 | Offline Backup / Restore 10-Pack |

Zero open code PRs. Wave-2 merge loop is done (PRs #121–#131 squash-merged
5 Dec 2026, branches pruned).

## Audit state

- **Audit #3 (main 5ae526a): NOT RECONCILED — 9 MAJOR, 35 MINOR.** SEC1/SEC2 CLOSED.
- **Audit #2 (main f74c027, handbook lens): NOT RECONCILED** — no Drift/SQLite
  store exists (JSON + SharedPreferences only); live data-loss bugs D3/D4/D6.
  Report: `~/workspace/your_files/sovereign-tagger-adversarial-audit-2-2026-12-04.md`.
- **BLOCKED: W2-11 (Q2) + W2-16 (Q10) not built** — fetch tripped an
  execution-risk flag; needs Glenn's go-ahead. Audit #4 is queued behind the
  same go-ahead.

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
- `createWriteRequest()` missing half of the MediaStore pattern — zero hits
  in any repo. Legacy `android.media.ExifInterface` still imported
  (`ExifOrientation.kt:8`, `StorageBridge.kt:16`) vs AndroidX 1.4.2.
- Wave 5: QA v1.2 placed on PR #117 (commit `65e6fe2`); QA delta track owed
  to this chat. LexiForge's FLV-P1 / QVV-P2 fixes are LexiForge-only, not Tagger.

## Masterbook program

Closed 6 Dec 2026 — 60 sets across 13 repos, zero book-sized Matrix gaps left.
Decisions: `docs/decisions/masterbook-closeout-2026-12-06.md`.
