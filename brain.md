<!-- Genesis: new file, 8 Dec 2026 — Sovereign Tagger repo-root cognitive file, 4-file protocol. Adapted from Vision-Engine's template (PR #47, head ccd0ada); content is Tagger-specific, not copied. -->
# brain.md — Sovereign Tagger

**What this file is.** Sovereign Tagger's repo-root cognitive file under
the 4-file Cognitive Root Protocol. A map, not an encyclopedia: directory
/ module topology, entry points, commands, and typed links to external
knowledge. Pointers only — never inline full docs. Every path in the
on-main sections below was verified against main's tree
(`e81b487`, 8 Dec 2026). Paths in open PRs are marked as such and are
NOT on main yet. Distinct from the Codex Brain skill and from the
Drive/SQLite Codex store.

## Read order

`soul.md` → `intent.md` → `memory.md` → `brain.md`, before touching
code. (`AGENTS.md` is the guaranteed cold-start entry point and carries
the same instruction.)

## Topology (on main)

```
.                               # repo root
├── AGENTS.md / CLAUDE.md / COLD_START.md / CONTRIBUTING.md
│                               # AGENTS.md: how to work here (cold-start entry point)
├── LICENSE / LICENSES.md / .license-waivers.json
│                               # GPLv3; license policy + waiver carve-outs (OSS5-A)
├── README.md / SECURITY.md / GHOSTBRAIN_OVERLAY_README.md
├── pubspec.yaml / pubspec.lock / analysis_options.yaml
├── acr_installer.py / download_whistle_assets.py
│   ghostbrain_tab_patcher.py   # root Python helpers
├── .blueprints/                # session docs: SESSION_HANDOFF, CURRENT_STATE,
│                               # ROADMAP, ARCHITECTURE, BLUEPRINTS (tracked)
├── .github/workflows/          # dart.yml + android-native.yml (CI)
├── .opencode/                  # agents/ (11), commands/ (3)
├── android/                    # Kotlin native — app module (StorageBridge,
│                               # Chaquopy bridge, splash, ExifOrientation)
├── assets/                     # backgrounds/, models/
├── docs/                       # handbooks/, artifact-chain/ (15 files),
│                               # audit-workorders/, qa/
├── docs/handbooks/             # 16 books on main (15 PDFs + README.md)
├── lib/                        # Dart — core/ (66), widgets/ (16), screens/ (10),
│                               # workbench/ (7), services/ (7), tabs/ (6)
├── shaders/                    # CyberBackdrop / wave surfaces
├── test/                       # Dart suite + python/ (19) + fixtures + goldens
├── third_party/                # audio_waveforms fork + README
└── tools/                      # check_license_waivers.py (stdlib-only)
```

## Modules

- `lib/core/` — storage client, Sentinel naming, tag I/O, GhostBrain
  matching core. Entry: `lib/core/storage_client.dart` (Dart-side
  thumbnail defaults: `size = 256`; book says 512 — T3A fixes this).
- `lib/tabs/` — tab surfaces (Library, Photos grid, Workbench, Forge,
  Ghost, Settings). `lib/screens/` — full screens. `lib/widgets/` —
  shared widgets incl. orb overlay.
- `lib/workbench/` — filter chain, tone render, queue, ReplayGain,
  save-preset. Entry: `lib/workbench/workbench_filter_chain.dart`
  (pure `buildWorkbenchFilterChain`, W2-11).
- `lib/services/` — audio session, playback, download jobs, model
  loading (llama.cpp GGUF via the canonical store, Whisper).
- `android/app/src/main/kotlin/com/sovereigntagger/` — StorageBridge
  (`loadPhotoThumbnail` `:356`, `loadArtwork` `:512`; T3-MAJ1 lives
  here), ExifOrientation, ThumbnailRepository (T3A — not yet built),
  splash (`installSplashScreen()` before `super.onCreate()`).
- `test/python/` — Python bridge tests (read, not run here — pytest
  absent on the VM). `test/` Dart suite incl. workbench, goldens,
  fixtures.

## Entry points

- `lib/main.dart` — app entry (`Brightness.dark` hardcoded at `:55`).
- `android/.../StorageBridge.kt` — SAF/media bridge: thumbnails,
  artwork, EXIF. Both `loadThumbnail` sites re-confirmed at `:356`
  and `:512` (8 Dec 2026, PR #143).
- `tools/check_license_waivers.py` — waiver checker (exit 1 on
  unwaived finding, expired waiver, never-waivable finding, or
  PURL/version mismatch).
- `spider.py` / `updater.py` — PR-M BLOCKED. Do not touch.

## Commands (exact; laptop is the acceptance authority)

- Dart suite (laptop): `flutter test` (full suite), `flutter analyze
  --no-pub` (expect "No issues found!" — end of plan only).
- Gradle gate (laptop, from `android/`): `.\gradlew.bat
  :app:testDebugUnitTest :app:lintDebug` (+ `:app:assembleDebug`
  for the full gate).
- Python bridge tests: read-only on this VM (pytest absent); run on
  the laptop.
- Waiver checker: `python tools/check_license_waivers.py` (stdlib-only).
- CI (`.github/workflows/`): `dart.yml` + `android-native.yml`.
  CI never proves device behavior — the Moto G gates are the
  acceptance authority for that.
- Device: Moto G 5G (2025, Android 16), serial `ZT4222BMWN`.

## Knowledge links (typed)

- **Handbooks on main** (`docs/handbooks/`, 16 books + `README.md`):
  Android Gradle KTS/NDK/16KB; Android Audio Oboe/Whisper; Android
  Graphics; Android Security Hardening; Android Sensors/GNSS/CameraX;
  CV/OCR/Drone 10-Pack v1.1; Dart/Flutter; Git/GitHub Actions; Local
  AI; MCP Servers/Agent Orchestration; Media FFmpeg/yt-dlp; Offline
  Backup/Restore/Encrypted Publishing; OSS Licensing/SBOM v1.1;
  Performance Profiling; Play Billing/Release; Testing & QA v1.2.
  (QA v1.2 vs D15 and Local AI 4-pack errors are stale — see Codex
  Brain check-in 8 Dec ~00:10 CST; Media/FFmpeg v1.1 rows still
  contradict pending the D2 pin.)
- **Artifact chain** (`docs/artifact-chain/`, 15 files on main):
  `plan/sentinel.md` folded in as the 16th chain file in PR #177.
- **Audit work orders** (`docs/audit-workorders/`): the audit #4/#5
  build queues. The VM-side master record is the workspace-local
  work-orders spec — see `memory.md` (label it workspace-local).
- **QA runs** (`docs/qa/`): D15-decided one-JSON-per-run log. First
  measured Moto G run still owed (Glenn-side).
- **Drive — "coding cheat sheets" folder** (Google Drive, link only —
  do not move; the Codex Brain skill inventories it by path, 64 sets).
  PDFs are human reading; the canonical agent memory is Markdown.
- **REA reports** (workspace-local): pass 1
  `~/workspace/your_files/sovereign-tagger-rea-2026-12-07.md`;
  pass 2
  `~/workspace/your_files/sovereign-tagger-rea-pass-2-2026-12-07.md`.
  11 copies merged (#171–#176, #178–#182).

## Pending — in open PRs, NOT on main (do not cite as on-main paths)

- `docs/state/` — VM state handoff snapshot (README index, audits,
  findings, specs, REA reports, triaged notes). PR #177 (draft, head
  `b60ad72`). Includes the canonical artifact-chain tree and the
  refreshed `REPO_STATE.md`. Triaged against pre-wave-1 main; refresh
  after the doc merges settle.
- `docs/REPO_STATE.md` + `docs/decisions/` — closeout decisions +
  repo-state snapshot. PR #147 (draft). Merges LAST, after its own
  correction/refresh. Landing coordinator owns it.
- `docs/handbooks/` additions — 2 books in PRs #145/#146 (ready for
  review; landing coordinator owns them).
