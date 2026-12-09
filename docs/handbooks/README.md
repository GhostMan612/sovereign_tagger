# Git/CI-CD Master Handbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the repo or its CI can read the same source.

- `git_cicd_master_handbook_2_xwvx.pdf` — Git/CI-CD master set, all 4 packs (Git rescue + gh CLI, Actions core/matrix/caching, security/OIDC/releases, capstone)

Fit: highest PR velocity of any repo, active audit-fix loop. Note the workflow-scope limit: every template writes .github/workflows/*, which this VM's token cannot touch — workflow changes are draft-from-here / Glenn-applies-it (same as the M7 patch). The handbook never mentions the 2,000 min/month cap, 20+ min queue waits, draft-PRs-needing-ready-for-review, MERGEABLE/CLEAN, or never-chain-branch-delete — all added as his Rules 9–12 in the notes.

Working notes (tuned to this repo): `~/workspace/research_notes/git-cicd-master-handbook-notes.md` on Phoenix's side.

## Update — Git / CI-CD 10-Pack (Dec 2026)

The 4-pack PDF has been swapped for the Git / GitHub Actions Complete 10-Pack Masterbook (`git_github_actions_complete_masterbook_5_xshs.pdf`, 20 pp). Packs 1–3 reproduced verbatim; Packs 4–9 new (Worktrees/Bisect/Clean Rebase; Supply-Chain & 40-Char SHA Pinning; Release Engineering & Attestations; Portability & Composite Actions; Rulesets/CODEOWNERS/PR Hygiene; .gitattributes/Hooks/Secret Purge); Pack 10 revised (20-row superset decoder — all 13 original rows preserved + 7 new).

Headlines: Pack 8 §2 names the token-scope limit IN THE BOOK ITSELF (first handbook to state it: standard fine-grained PATs without the workflows scope cannot push edits to .github/workflows/*.yml — agents draft workflow patches for human review and local push). Pack 8's draft-PR lifecycle command VIOLATES Glenn's Rule 11 (gh pr ready && gh pr merge --squash --delete-branch chains the branch delete after the merge — the exact pattern that killed PR #23's head branch on 4 Dec; the && does not save it — ready → verify the merge commit on main → delete as a separate step). All three SHAs printed in Packs 5–7 are REAL (verified live via gh api). Template 2's hostile audit was run against current heads — headline items clean (no pull_request_target anywhere; no raw ${{ github.event.* }} in run: blocks; continue-on-error and || true hits benign); remaining: mutable @v4 tags everywhere except Atlas; missing concurrency in 6 repos' workflows; missing .gitattributes in 7 of 9 repos; no release.yml anywhere; no Dependabot anywhere. Pack 6 is the direct answer to G3-4/G4-4 (no release.yml); its windows-2022 pin matches TCS; its R8 mapping.txt archive row closes the LexiForge K2 gap. Pack 7 names the exact bug that broke the Gradle book's Pack 6 script (strtonum() on ubuntu-latest's mawk — use python3 for hex/math/ELF checks). Glenn's Rules 9–12 still need appending (the 10-pack absorbed only one — the token limit). M7 patch: removes branches: [main] from pull_request: in both Tagger workflows (still unpushed — token scope).

Working notes: ~/workspace/research_notes/git-cicd-master-handbook-notes.md (595 → 1,320 lines) on Phoenix's side.

# OSS Licensing / Compliance / SBOM Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `oss_licensing_compliance_sbom_complete_masterbook_0_zd9d.pdf` — OSS Licensing, Commercial Compliance & SBOM Governance Complete 10-Pack Masterbook, all 10 packs, 12 pp A4 (Pack 10 first, then Packs 1–9; real Title/Subject metadata, Author Gemini — no date/version). Packs: 1 License Taxonomy; 2 Copyleft & Linking; 3 AI Model & Weight Terms; 4 Media, Fonts & Maps; 5 Android Attribution (AboutLibraries 15.3.0 strict mode); 6 Polyglot Auditing; 7 SBOM Standards (CycloneDX 1.7, SPDX 3.0, CISA 2026 elements, PURL, ML-BOM); 8 Dual-License & NOTICE; 9 CI License & SBOM Gates; 10 Gallery, Decoder & Index (4 blueprints, 22-row decoder, 4 agent prompts, 10 Golden Rules).

Fit here (strong — GPL-first repo): Pack 9's hard-block tier (GPL-* fails PR) is incompatible with the Tagger as printed — the Tagger IS GPLv3 by design (root LICENSE is the full GPL-3.0 text; LICENSES.md, 112 lines, documents the deliberate `ffmpeg_kit_extended_flutter` `type: "full", gpl: true` build, libx264 + GPL DSP filters). The allow-list needs a GPL carve-out — GPL in "Review Required", not "Hard Block". Pack 5's "verify --enable-gpl is off" does NOT apply here for the same reason. Pack 3's ML-BOM is adjacent: the Whisper model is already SHA-pinned (`WhisperModel.expectedSha256`, `whisper_model.dart:18`). Zero license/SBOM CI gates exist in any repo — Pack 9 is greenfield everywhere.

Corrections, verified in code: C2 — Pack 9's CI workflow as printed violates Glenn's SHA-pin decision AND is a fragment (`anchore/sbom-action@v0`, `aquasecurity/trivy-action@master`; no `on:`/`name:`/checkout) — do NOT copy verbatim; re-pin to SHAs first (checkout v4.2.2 = `11bd71901bbe5b1630ceea73d27597364c9af683`). C3 — Pack 9's `scanners: "license"` + `severity: "HIGH,CRITICAL"` combination is suspect (license findings carry no severity) — verify before copying. C16 — LICENSES.md already documents the GPL FFmpeg decision. C1 — Pack 6 mislabels JUCE/Tracktion as AGPLv3; both are GPLv3/commercial dual (TCS lens, not Tagger). C18 — "CISA 2026 elements" is unsourced framing (CISA's SBOM minimum-elements guidance is 2021).

Decisions for Glenn: D4 Tagger GPL carve-out in the Pack 9 policy; D3 Pack 9 gate adoption order + SHA re-pinning (workflow-file changes are token-blocked for this VM — draft-from-here, Glenn applies).

Working notes (tuned to this repo): `~/workspace/research_notes/oss-licensing-compliance-sbom-master-handbook-notes.md` (on Phoenix's side).

## v1.1 (5 Dec 2026) — Patched

PDF swapped to `oss_licensing_compliance_sbom_complete_masterbook_v1_1.pdf` (1,494,330 bytes, +2,061 vs v1; 12 pp A4). Exactly 4 change sites, all in Packs 6 and 9; Packs 1–5, 7, 8, 10 are text-identical.

- **C1 FIXED** — Pack 6 now reads JUCE/Tracktion GPLv3, not AGPLv3, in both the ecosystem table and the dual-license callout (which now states "GPLv3 (not AGPLv3—no SaaS network-use trigger)"). Minor wording loss: "and license keys" dropped from the tracking sentence — keep license-key tracking anyway.
- **C2 PARTIALLY FIXED** — Pack 9's CI workflow now has a trigger (`on: [pull_request, push]`) and all three actions are `@<40-char-commit-sha>` placeholders with "never @v4/@v0/@master!" warnings. A placeholder is not a pin — real SHAs must be resolved first (D11); still missing `name:`, `permissions:`, and step names. Still do NOT copy verbatim.
- **C5 PARTIALLY FIXED** — the hard-block tier now reads "Fails PR (exempt own GPL-3.0 on GPLv3-by-design repos)" and the Trivy comment says to allowlist own GPL-3.0 in policy. But it is a parenthetical, not a worked policy (no allowlist snippet, no waiver-entry shape), and Pack 10's decoder row and Golden Rule 9 still read as unconditional "block GPL-*". The Tagger carve-out mechanism still has to be designed (D4/D12).

> Tagger is GPLv3-by-design: Pack 10 Rule 9 / decoder row apply with the `.license-waivers.json` carve-out (own GPL-3.0 only); AGPL/CC-BY-NC/NOASSERTION remain unconditional blocks.
- **C3 STILL WRONG** — `severity: "HIGH,CRITICAL"` retained verbatim next to `scanners: "license"`. C17/C18/C6/C19 untouched. All other v1 findings stand as filed.

# FFmpeg + QA Master Handbooks (Dec 2026)

Reference sets handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app or its tests can read the same source.

- `media_ffmpeg_ytdlp_complete_masterbook_9_87ry.pdf` — Media Processing, FFmpeg & yt-dlp Complete 10-Pack Masterbook, all 10 packs, 21 pp (FFmpeg core pipeline/containers/codecs; audio/loudness/ID3/cover art; video filters/filter_complex/GPU/HLS; yt-dlp core acquisition/formats; yt-dlp audio/playlists/chapters/tags; yt-dlp Python API/hooks; EXIF/ID3/Mutagen; subtitles/Whisper/waveforms; production pipelines/Media3/security; gallery/decoder/index)

This 10-pack SUPERSEDES the FFmpeg 4-pack previously on this branch (ffmpeg_master_handbook_4_ai7q.pdf, removed in this commit). Packs 1–3 are unchanged from the 4-pack; Packs 4–9 are new; Pack 10 is the revised gallery.
- `qa_master_handbook_5_wxwl.pdf` — Testing & QA master set, all 4 packs (test pyramid/unit/doubles, integration/contract/DB/API, E2E/Compose UI/ADB/CI gates, capstone)

Fit: FFmpeg is this repo's core media layer (FFmpegKit queued executor, media probe/forensics, Whisper prep, YouTube bridge) — Pack 2 is the tagging/loudness/Whisper core, Pack 3 §3.4's concat rule is the YouTube-segment sync fix. QA: Python 86/86 is already Pack 1-shaped; D3/D4/D6 are Pack 2's "never mock SQL" rule verbatim; M2 Flat Curve is Pack 1's "assert observable outputs". Note: NVENC is inert here (Latitude CPU-only, Moto G no NVIDIA GPU) — h264_mediacodec is the on-device path; AV1 (libsvtav1) is UNVERIFIED in ffmpeg_kit_extended_flutter — don't promise AV1 output until confirmed present. Terminological tension: handbook "loudness" (EBU R128 mastering) vs Tagger "Flat Curve" (app DSP) — different things, keep them apart.

New in the 10-pack: yt-dlp Packs 4–6 (grabber format discipline — PR #90's -S lesson; bridge.py shape; SSRF guards), Pack 7 EXIF/ID3 (mutagen tag-only writes), Pack 8 subtitles/Whisper (subtitle fetch is cheaper than Whisper B1), Pack 9 production/security (M1 heavy-op guard shape — Pack 10 Prompt 3 is effectively a pre-written M1 work order).

Working notes (tuned to this repo): `~/workspace/research_notes/ffmpeg-master-handbook-notes.md` (1,343 lines) and `~/workspace/research_notes/qa-master-handbook-notes.md` on Phoenix's side.

Note: the Git/CI-CD handbook set lives on sibling branch `docs/handbooks-git-cicd-2026-12-04` (PR #116) — if both land, the two README.md files need a one-line merge.

## Update — Testing / QA 10-Pack (Dec 2026)

The QA 4-pack PDF has been swapped for the Testing / QA Master Complete 10-Pack Masterbook (`testing_qa_master_complete_masterbook_4_u7fo.pdf`, 21 pp). The Media/FFmpeg/yt-dlp 10-Pack PDF is untouched. Packs 1–3 reproduced verbatim; Packs 4–9 new (Property-Based Testing, Fuzzing & Mutation Testing; Snapshot, Visual Regression & Golden-File Testing; Async, Concurrency, Race-Condition & Stress Testing; AI, RAG & Agent Evaluation: Golden Sets & Recall@K; Performance, Load & Soak Testing; Flaky-Test Triage, Coverage Strategy & Quality CI); Pack 10 revised (20-row superset decoder — all 13 original rows preserved + 7 new; the 4-pack's Top 8 Golden Rules and Templates A–C are NOT reprinted — retained in the notes §10.5/§10.6, still valid).

Fit here: Pack 6 §1 is the pre-written M1/M4 race test (barrier-forced two-contender test — exactly one "accepted", one "busy"; guard.try_run(tag) is the book's own invented example API — the shape transfers, not the name). Pack 5 (Flutter goldens, Linux-only font trap). Pack 2 (Fake-first for D3/D4). Pack 4 (adoption everywhere — zero PBT/mutation tooling in any repo; highest ROI: Tagger Sentinel path invariant; mutation audit first on critical guards). Pack 7 (B1 eval harness). Pack 9 (flake triage + SHA CI).

Corrections: internal contradiction resolved in favor of Pack 9 (Pack 3 §4 CI starter is tag-pinned @v4 while Pack 9 §2 template is SHA-pinned — both Pack 9 pins VERIFIED real: checkout v4.2.2, upload-artifact v4.6.2 19 Mar 2025; first CI template in any handbook SHA-pinned as printed; caveats: v4.6.2 predates the Dec 2025 punycode fix — v7 exists; template assumes uv while the hub has no uv.lock; no paths: filter, no concurrency:). Tagger Python suite count discrepancy FLAGGED, not resolved (4-pack notes 86/86; audit-2 64/64; grep counted 116 def test_ across 12 files; no pytest config at root; system python3 has no pytest — do not cite any of the three numbers as current truth until the suite runs in its venv). Zero PBT/mutation tooling exists in any repo (verified). TSan does not catch A-M2 (TCS) — only detection remains the TCS Pack 6 §6.4 dummy-buffer drive test.

Working notes: ~/workspace/research_notes/qa-master-handbook-notes.md (627 → 1,611 lines) on Phoenix's side.

## v1.1 (5 Dec 2026) — Patched (QA-M14 & QA-M15)

QA PDF swapped to `testing_qa_complete_masterbook_v1_1.pdf` (1,602,350 bytes; 21 pp A4 — v1 was 21 pp too, so this is a patch revision, not an expansion). The Media/FFmpeg/yt-dlp PDF is untouched. The whole v1→v1.1 diff is 43 lines with one content change site.

- **QA-M14 gap FIXED in-book** — Pack 9 p.1 callout: assert `ActivityScenario.recreate()` + `StateRestorationTester` survive rotation, dark-mode flips, and process death via `SavedStateHandle`/`rememberSaveable`, zero duplicate collectors. All four APIs are real. Caveats: a callout, not a section — no example test body, no CI placement; sits on Pack 9 rather than Pack 3; decoder gains no row for it. Gap still open in code (zero hits in LexiForge).
- **QA-M15 gap FIXED in-book** — Pack 9 p.1 callout: versioned table/JSON with `device_model`, `android_api`, `git_sha`, `cold_start_ms`, `peak_rss_mb`, pass/fail evidence. Caveats: no storage location, no example JSON, **no timestamp and no test/suite name** in the field list. No device-results log exists yet in code.
- **Two regressions in the book, carried as workspace rules** — the 24-hour flake-quarantine SLA ("fix flakes within 24 hours or quarantine") is DROPPED entirely, and the test-data-builders pattern (`make_user(role="admin")`) is DROPPED entirely. Keep both as standing practice despite the book dropping them.
- **Still wrong, unchanged** — Pack 3 §4 YAML starter still pins `actions/checkout@v4` / `actions/upload-artifact@v4` (internal contradiction with Pack 9 §2 stands, resolved in favor of Pack 9 as before); `--cov-fail-under=80` still printed as a hard gate (ratchet rule stands). Delta track, not a full re-audit, for the QA lens.

## v1.2 (6 Dec 2026) — Patched (Full QA-M14/QA-M15)

QA PDF swapped to `testing_qa_complete_masterbook_v1_2.pdf` (1,601,566 bytes; 21 pp — still a patch revision, not an expansion). The Media/FFmpeg/yt-dlp PDF is untouched. Exactly ONE content change site.

- **QA-M15 callout revised, Pack 9 p.1 — C2 FIXED** — the field list is now printed as a JSON object with a storage path (`docs/qa/device_results.json`) and the two missing fields added: `timestamp_utc` and `suite_name`. The v1.1 caveats (no storage location, no timestamp, no test/suite name) are all closed in-book. New decisions D15–D17: D15 adopt the v1.2 M15 field list verbatim; D16 single accumulating file vs one-file-per-run (book prints one path, not a policy — decide per repo); D17 status enum recommended `pass | fail | flaky | quarantined`.
- **C4 partially restored** — the 24-hour number is back, but for flakes only ("fix flakes within 24h or quarantine"); the standalone Quarantine Policy callout is NOT restored, so D13 remains the authority for red builds generally.
- **C5 still dropped** — test-data builders (`make_user(role="admin")`) remain out of the book; D14 standing practice unchanged.
- **Still wrong, unchanged** — Pack 3 §4 YAML starter still pins `actions/checkout@v4` / `actions/upload-artifact@v4`; `--cov-fail-under=80` still printed as a hard gate (ratchet rule stands).
- **C10 new** — the title overstates the patch: "v1.2 Patched: Full QA-M14/QA-M15" when the only content change is the M15 callout (M14 is unchanged from v1.1). Delta track, not a full re-audit, for the QA lens.

# Performance Profiling Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `performance_profiling_complete_masterbook_7_mxry.pdf` — Performance Profiling Complete 10-Pack Masterbook, all 10 packs, 21 pp (Profiling Mindset/Metrics/Flamegraphs; Android Perfetto/Trace/Frame Jank; Android Startup & Baseline Profiles; Memory/GC/Native Heaps/Leaks; Real-Time C++ & Audio DSP/JUCE; Python/FastAPI/Async I/O; SQLite/Room/sqlite-vec; GPU/Compose/Shaders/Thermals; Benchmarks/Load Tests/CI Gates; Visual Gallery/Decoder/Index)

Fit here: Pack 4 Memory (141 MB Whisper model, B2 thumbnails), Pack 6 Python, Pack 7 SQLite/Room (the book is the case for the Drift vault — the audit headline is NO SQLite store), Pack 9 Benchmarks. Caveats: Flutter/Dart profiling is NOT covered by the book (no DevTools/Dart-AOT equivalents); the book's figures are unsourced ranges — guidance, not measurements for this app.

Working notes (tuned to this repo): `~/workspace/research_notes/performance-profiling-master-handbook-notes.md` on Phoenix's side.

# MCP Servers & Agent Orchestration Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `mcp_servers_complete_masterbook_v1_1.pdf` — MCP Servers & Agent Orchestration Complete 10-Pack Masterbook v1.1, all 10 packs, 12 pp (MCP SDK v2 & IPv4 127.0.0.1 Fix; Retry Budget 2 & Circuit Breakers; stdio Framing / Logging / Isolation; Zod Input/Output Contracts; Local Daemon Bridges 11450/8787; Streamable HTTP Origin/Auth; Multi-Agent Concurrency Locks; Structured isError Payloads; Automated Conformance CI; Visual Capstone & Index). Re-placed 9 Dec 2026: v1.1 adds MCP SDK v2, the IPv4 127.0.0.1 fix (29 hits), and Local Daemon Bridges 11450/8787 (5 "11450" hits vs 1 in the superseded book). Format note: v1.1 is a 1-page-per-pack visual set (12 pp) vs the superseded 21 pp text book; the complete PDF was verified to contain all 9 chapter pages + the 3-page capstone (page counts 9x1+3=12; extracted-text lines sum exactly, 155+81=236).
Pack numbers in the Fit note below refer to the superseded edition; v1.1 re-titles the packs — see the chapter list above.

Fit here: Pack 4 (Ghost tool schemas + allowlist), Pack 5 (sandboxing/secret denylist — SEC1/SEC2 AES-256-GCM is the same boundary in Dart), Pack 6 (Whisper transcribe as an async job_id — the shape B1 needs), Pack 9 (tests). Caveat: Pack 2's FastMCP templates do not apply verbatim to Glenn's hand-rolled stdlib MCP servers (vault + overlay, protocol 2024-11-05) — migration target, not current code.

Working notes (tuned to this repo): `~/workspace/research_notes/mcp-servers-agent-orchestration-master-handbook-notes.md` on Phoenix's side.

# Android Gradle KTS / NDK / 16 KB Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_gradle_kts_ndk_16kb_complete_masterbook_v1_2.pdf` — Android Gradle KTS / NDK / 16 KB Complete 10-Pack Masterbook v1.2, all 10 packs, 12 pp (Play API 35/36 & 16 KB Deadlines; Version Catalogs & BOMs; Convention Plugins & Cache; KSP Per-Variant Schemas; NDK r28 / CMake 16 KB Flags; Portable 16 KB CI (No gawk); R8 Full Mode & Keep Rules; Signing & Reproducible AABs; 40-Char SHA CI Pins; Visual Capstone & Index). Re-placed 9 Dec 2026: v1.2 adds the Play API 35/36 deadline table (compileSdk/targetSdk 35/36; 16 KB mandatory Nov 1 2025+), NDK r28, R8 Full Mode, signing/reproducible AABs, and fixes the two recorded corrections in-book (see Corrections). Format note: v1.2 is a 1-page-per-pack visual set (12 pp) vs the superseded 21 pp text book; the complete PDF was verified to contain all 9 chapter pages + the 3-page capstone (page counts 9x1+3=12; extracted-text lines sum exactly, 148+73=221).
Pack numbers in the Fit/Corrections notes below refer to the superseded edition; v1.2 re-titles the packs — see the chapter list above.

Fit here: Pack 6 (prebuilt-AAR warning — FFmpegKit — is the live 16 KB case, not the NDK pin rule), Pack 5 (NDK/CMake — FFmpegKit AARs), Pack 7 (signing for sideload APKs). Verified repo facts: Groovy Gradle, compileSdk 36, targetSdk/minSdk/ndkVersion all Flutter-managed, 64-bit only, minifyEnabled true. No libs.versions.toml.

Corrections (superseded edition; FIXED in v1.2 — kept here as history): the Pack 6 CI script was BROKEN as written — strtonum() is a gawk extension; ubuntu-latest runners have mawk. v1.2 Pack 6 ("Portable 16 KB CI — No gawk") replaces it with a python3 + readelf verifier, and Pack 1 carries an explicit "v1.2 Errata Fix" note for it. Pack 9's workflow was tag-pinned (not SHA-pinned), had no paths: filter and no concurrency: cancel-in-progress — v1.2 Pack 9 ("40-Char SHA CI Pins") pins every action to an immutable 40-character SHA. Do not copy the superseded patterns.

Working notes (tuned to this repo): `~/workspace/research_notes/android-gradle-kts-ndk-16kb-master-handbook-notes.md` (1,142 lines) on Phoenix's side.

# Android Audio / Oboe / Whisper Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_audio_oboe_whisper_complete_masterbook_12_1mxg.pdf` — Android Audio / Oboe / Whisper Complete 10-Pack Masterbook, all 10 packs, 21 pp (Android Audio Stack & APIs; Oboe C++ Shell & Prefab; Disconnects/Buffers/XRuns; Lock-Free JNI Audio Bridges; Mic/AudioFocus/Foreground; Voice DSP/Resampling/VAD; On-Device whisper.cpp; Playback/Media3/Metronomes; Audio Testing/Latency/CI; Master Index & Visual Gallery)

Fit here, first: Pack 1 (AudioRecord vs Oboe decision; PcmRecorderBridge rate query), Pack 6 (HPF + VAD front-end for the Whisper path, either engine), Pack 7 (B1 migration spec — see below), Pack 8 (playback via just_audio/audio_service, ExoPlayer underneath; SoundPool already used for UI sounds), Pack 9 (audio tests). The book's examples name MemoirForge (com.sovereign.memoirforge), not Tagger — guidance transfers, package names don't. Pack 9 hardcodes ADB serial ZT4222BMWN — substitute Glenn's serial and package before running anything.

CORRECTIONS, verified in code: the Tagger does NOT use whisper.cpp — it transcribes through FFmpegKit's `whisper` audio filter (lib/core/speech_to_text.dart:162). No whisper_full(), no abort_callback, no n_threads, no whisper.cpp anywhere; zero Oboe hits in lib/ or android/. Pack 7 is a MIGRATION SPEC, not a description of current code. Model mismatch: Tagger's model is FP32 base.en (ggml-base.en.bin, 147,964,211 bytes, SHA-256 pinned a03779c8…) vs the book's Q5_1 (~60 MB) — whether the FFmpegKit filter accepts a Q5_1-quantized model is unverified; switching models is a product decision, not a drop-in. B1 CORRECTION: the "nonexistent Settings download" leg is STALE — the Settings download exists and is wired (_downloadWhisper, settings_screen.dart:1335, button ~1518, with progress, cancel, and status copy). What remains of B1: model not bundled, fail-closed out of the box, FFmpegKit filter path (no abort hook, no thread control, no streaming partials). The SHA-256 guard Pack 7 demands ALREADY EXISTS (WhisperModel.isReady() verifies exact bytes + SHA-256 via ModelDigest.matches; downloads go to a .part file; installVerifiedPart installs only after verification). Oboe pin 1.9.3 is stale — current is 1.11.2 (Nov 23, 2026). n_threads = 4 is wrong for the Dimensity 6300 (2x A76 + 6x A55 — only two performance cores); n_threads = 2 may beat 4 on RTF — benchmark on the phone.

Decision for Glenn (D1): stay on the FFmpegKit filter with FP32 base.en, or migrate to whisper.cpp Q5_1 + Pack 6 front-end + abort + single worker queue.

Working notes (tuned to this repo): `~/workspace/research_notes/android-audio-oboe-whisper-master-handbook-notes.md` (1,377 lines) on Phoenix's side.

# Android Sensors / GNSS / CameraX Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_sensors_gnss_camerax_complete_masterbook_15_xcdv.pdf` — Android Sensors / GNSS / CameraX Complete 10-Pack Masterbook, all 10 packs, 21 pp (Offline GNSS & LocationManager; Track Recording/GPX/Battery; Compass/Barometer/Fusion; CameraX Preview & Capture; EXIF/Geotagging/Thumbnails; Field Math/Grids/Solar-Lunar; BLE/Wi-Fi Direct/USB OTG; Permissions/MediaStore/Doze; Field Testing & Device QA; Master Index & Visual Gallery)

Fit here (narrow, Pack 5 only): Pack 5 — the B2 fix shape, with a refinement. Tagger B2 REFINED, verified in code: the rotation helper already exists (ExifOrientation.kt, all 8 orientation values, unit-tested) + StorageBridge.applyExifRotation() exist, and the full-photo path always applies them (loadPhoto, :367-368). But the grid (photos_screen.dart:120 → loadPhotoThumbnail, :346) tries the OS-cached contentResolver.loadThumbnail FIRST (:352, no explicit rotation) and only falls back to decode + rotate (:356) when it is null. So the audit's "grid thumbnails never EXIF-corrected" is precise about the PRIMARY path, not the whole app. The book's §5.3 presents loadThumbnail as the instant-grid answer WITHOUT warning that its orientation depends on the MediaStore thumbnailer. Remaining B2 work is forcing rotation on the loadThumbnail path (or dropping it for the grid), not writing a rotation helper. Also: the book says never use legacy android.media.ExifInterface ("buggy on streams"); the Tagger's StorageBridge.kt imports exactly that — Vision is already correct (AndroidX 1.4.1).

Decision for Glenn: D3 Tagger B2 path choice (force rotation on the loadThumbnail grid path vs drop it for the decode path) + AndroidX import swap.

Working notes (tuned to this repo): `~/workspace/research_notes/android-sensors-gnss-camerax-master-handbook-notes.md` (1,328 lines) on Phoenix's side.

# Android Graphics Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_graphics_complete_masterbook_v1_1.pdf` — Android Graphics Complete 10-Pack Masterbook v1.1, all 10 packs, 12 pp (Play API 36 / Edge-to-Edge / 16 KB; Compose Canvas drawWithCache; AGSL Runtime Shaders; graphicsLayer Blur & Compositing; Filament PBR glTF 16 KB; Lottie & dotLottie Budgets; Shared Elements & Predictive Back; SurfaceView / HardwareBuffer / Vulkan; JankStats / gfxinfo / Screenshot CI; Visual Capstone & Index). Re-placed 9 Dec 2026: v1.1 adds API 36 + 16 KB coverage (18 "API 36" hits, 22 "16 KB" hits vs 0 "API 36" in the superseded book) and closes the API-36 stale label. Format note: v1.1 is a 1-page-per-pack visual set (12 pp) vs the superseded 21 pp text book; the complete PDF was verified to contain all 9 chapter pages + the 3-page capstone (page counts 9x1+3=12; extracted-text lines sum exactly, 144+81=225).
Pack numbers in the Fit/Corrections notes below refer to the superseded edition; v1.1 re-titles the packs — see the chapter list above.

Fit here (discipline-only): Pack 4 (JankStats & FrameMetrics — FIRST in-app frame measurement coverage in ANY set; window-level, applies to the Flutter app too), Pack 9 (gfxinfo/overdraw/JankStats apply here; Paparazzi does not — Flutter, use matchesGoldenFile), Pack 5 + Pack 7 (graphicsLayer/RenderEffect and motion — Flutter Hero/SpringSimulation equivalents only). The Tagger has Flutter CustomPaint painters (crop, PCM wave, page transitions) and no golden tests. Gap 1 is STILL OPEN: the book has no bitmap/EXIF content at all — no help for Tagger B2.

Corrections: the new 15-row decoder is NOT a superset of the 4-pack's 13-row decoder — 7 rows dropped (including the matc version-mismatch row); both decoders are kept in the notes (§10.7). Pack 4's version pin is stale — book prints metrics-performance:1.0.0-beta01; stable 1.0.0 released 8 Oct 2025. Pack 7's shared-element example has a real code bug as printed (itemId undefined — fixed to "card-$id" in the notes).

Working notes (tuned to this repo): `~/workspace/research_notes/android-gfx-master-handbook-notes.md` (757 → 1,697 lines) on Phoenix's side.

# Dart / Flutter Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `dart_flutter_complete_masterbook_1_qje5.pdf` — Dart / Flutter Complete 10-Pack Masterbook, all 10 packs, 29 pp (UI/Layouts/Screens; CustomPainter/Audio/GLSL; State/Isolates/Native; DevTools/Impeller/Profiling; Dart 3 Sealed/Patterns/Records; go_router & Adaptive Layouts; Offline Storage/Drift/Files; Pigeon/FFI/Heavy-Op Guards; Testing/Goldens/Flutter CI; Master Index & Visual Gallery). This is the 10-pack EXPANSION of the original 4-pack (Packs 1–3 reproduced verbatim — 6+4+4 pp, which is why this book is 29 pp instead of 21; Packs 4–9 new; Pack 10 revised). The 4-pack's 18-widget gallery and T1–T3 templates are NOT reprinted — retained in the notes §28, still valid.

Fit here, first: Pack 8 §2 — the pre-written M1 work order (single-slot cancellable HeavyOpGuard + decoder row 9 "Double-tap triggers OOM native crash — two FFmpeg/Whisper/tagger ops ran at once" + Prompt 2; the Tagger has no such guard today — the only "guard" in the workbench is a RAM-guard warning for heavy mixes, which unloads EmbeddingGemma but does not serialize ops; M1 still open). Pack 4 (DevTools/Impeller/Profiling — first Flutter-side frame measurement in ANY set: addTimingsCallback + --profile + UI vs Raster bars + Heap Diff; the Dart twin of the Graphics book's Pack 4 JankStats). Pack 7 (Drift — PR-N: Drift vault vs smaller JSON path). Pack 9 (goldens for orb/list, traceAction scroll benchmark, SHA-pinned CI — M7-adjacent). Pack 5 (sealed Doctor states, TagOpState example is literally Tagger-shaped). Pack 6 (go_router — adoption, no go_router dep today).

Corrections, verified in code: the book invents identifiers that look Tagger-shaped but aren't in the repo — Pack 3/8's example channel com.sovereign.app/audio exists nowhere; the real channels are com.sovereign.tagger/<feature> (10 MethodChannels: acrcloud, audio_fx, embeddings, id3, pcloud_auth, pcm_recorder, secrets, sfx, spider, storage; plus EventChannels pcm_events, share, ytdlp_events). Pack 7's sovereign_tagger.db filename is invented — there is no Drift/SQLite store in the Tagger at all (JSON + SharedPreferences only, audit-2 verified). Four packs describe things the Tagger does NOT have (no go_router, no flutter_riverpod, no pigeon, no dart:ffi, no flutter_native_splash, no flutter_secure_storage, no drift/sqflite) — migration specs, not current code. Pack 4 §2 snippet is broken as printed (dev.log('...') string literal breaks across two lines — Dart syntax error, corrected in the notes). Stale flags: --trace-skia is legacy (Perfetto is the current path); --enable-impeller is a no-op (Impeller is default); flutter drive is the legacy route (modern: flutter test integration_test). The 4-pack's two reconstructed snippets are now VERIFIED verbatim (VoiceOrbPainter, WaveformPainter). B1: NO pack covers Whisper — closest is Pack 8's guard/cancel story, which does not add cancellation to the filter itself; B1's source remains the audio book Pack 7 + the MCP lens. B2: Pack 4 decoder row 4 (cacheWidth: 256 + 64 MB cap — the grid OOM rule) + Pack 10 decoder row 2 (EXIF work belongs in Isolate.run()) are adjacent; the rotation fix itself is NOT in this book — its source is the sensors book Pack 5.

Decisions for Glenn: D1 go_router + Riverpod adoption; D2 Drift adoption (PR-N); D3 HeavyOpGuard / M1 (build the guard as written, or assign-vs-delete); D4 Pigeon migration (all ten com.sovereign.tagger/* channels, or new bridges only); D5 flutter_native_splash adoption; D6 flutter_secure_storage / SEC2.

Working notes (tuned to this repo): `~/workspace/research_notes/dart-flutter-master-handbook-notes.md` (357 → 1,134 lines) on Phoenix's side.

# Android Security Hardening Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_security_hardening_complete_masterbook_3_lky8.pdf` — Android Security Hardening Complete 10-Pack Masterbook, all 10 packs, 21 pp (Secrets, Keystore & Cryptography; Network, TLS, OkHttp & WebView; Manifest, IPC, Storage & Release; Biometrics, CryptoObject & StrongBox; SQLCipher, Scoped Storage & Privacy; Deep Links, Intent Redirection, Tapjacking & Providers; NDK Memory Safety, JNI & ELF; OAuth2 PKCE, Passkeys & Sessions; Security Testing, R8 & SHA CI; Threat Gallery & Master Index). This is the 10-pack EXPANSION of the original 4-pack (Packs 1–3 reproduced verbatim; Packs 4–9 new; Pack 10 revised — 20-row superset decoder, all 13 original rows preserved + 7 new; Top 8 Golden Rules retained).

Fit here: Packs 1, 2, 5, 6, 8, 9, 10. Pack 5 §5.2 (FLAG_SECURE/EXTRA_IS_SENSITIVE) is the applicable half — §5.1 doesn't apply (no Room store). Pack 7's readelf check is the applicable half (FFmpegKit prebuilt AARs can't take the flags). Pack 8's Custom Tabs + PKCE row needs checking against the pCloud flow (unverified in this read).

Corrections, verified in code: Tagger manifest posture now VERIFIED (allowBackup="false" + dataExtractionRules + fullBackupContent + networkSecurityConfig + usesCleartextTraffic="false" all present). requestLegacyExternalStorage="true" still set — flag, don't assume. SEC2 residual — lazy migration, no boot sweep — still open. Pack 9's CI template has the same two gaps as the Gradle book's Pack 9 (no paths:, no concurrency:); its checkout SHA (11bd7190…) is the real v4.2.2 SHA. Pack 5's finally { passphraseBytes.fill(0) } reproduces IndiOSINT's confirmed SEC-H3 bug — do NOT paste it onto a SupportFactory (Room opens connections lazily, SupportFactory retains the passphrase).

Working notes (tuned to this repo): `~/workspace/research_notes/android-sec-master-handbook-notes.md` (836 → 1,914 lines) on Phoenix's side.

# Local AI Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `local_ai_complete_masterbook_3_ib7k.pdf` — Local AI Complete 10-Pack Masterbook, all 10 packs, 24 pp. Packs 1–3 reproduced VERBATIM (same sections, numbers, examples; only visible change is a "KV Cache Preservation Rule" callout on Pack 3 p.1). All four 4-pack errors carried over unchanged: Ollama 11434 in the chooser, "nomic (384d)", "pin n_threads to your 4 performance cores", 3B "mobile sweet spot". Packs 4–9 NEW (2 pp each): 4 KV-Prefix Caching & Sessions; 5 Android NDK llama.cpp (atomic abort, single-slot JNI Mutex, onTrimMemory(), 16 KB ELF); 6 Structured Output & Speculative Decode; 7 Embeddings, VLMs & Rerankers; 8 Model Delivery & SHA-256 (Range resume, .part, atomic rename, 1.5x free-space check); 9 Benchmarking & CI (llama-bench -r 3 -o json, VmHWM, zero-GPU SHA-pinned CI gate). Pack 10 revised gallery: 4 blueprints rewritten; 18-row strict-superset decoder — all 10 original rows preserved + 8 new, no regression; tier chooser unchanged; 2 new templates (hardened Android JNI engine; hostile read-only audit).

Fit here: Pack 8 (Model Delivery & SHA-256 — ALREADY BUILT in the Tagger: WhisperModel.isReady() SHA-256 + .part + installVerifiedPart, digest a03779c8… — the book's shape matches the shipped code; LexiForge is the one missing it), Pack 5 (single-slot JNI Mutex — the M1 guard shape), Pack 4 (sessions). Pack 10 Template 1 is the engine work order.

Corrections: Pack 5 is wrong for Glenn's phone twice ("1B–4B on mid-range phones" + "n_threads typically 2–4": Dimensity 6300 has exactly 2 performance cores — 2× A76 + 6× A55 — so n_threads = 2; and Pack 5's "<1.2 GB peak RSS for 1B–3B" contradicts Pack 1's own 2.2 GB figure for 3B — the <1.2 GB budget only works for ~1.5B). The Tagger does NOT use whisper.cpp (transcribes through FFmpegKit's whisper audio filter — Pack 7 is a migration spec, not a description of current code). Pack 2 still shows 11434; 11450 wins. Pack 6 is GPU-shaped and one generation behind.

Decisions for Glenn: D6 Pack 10 Template 1 as the LexiForge/Tagger engine work order; D10 llama-bench acceptance run on Moto G + Latitude (still unrun).

Working notes (tuned to this repo): `~/workspace/research_notes/local-ai-master-handbook-notes.md` (580 → 1,509 lines) on Phoenix's side.

# Play Billing & Store Release Engineering Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `play_billing_release_complete_masterbook_4_eitb.pdf` — Play Billing & Store Release Engineering Complete 10-Pack Masterbook, all 10 packs, 14 pp (Pack 10 sits first in the PDF file order, then Packs 1–9). Packs: 1 PBL 9.1 Core & Products; 2 Ack, Pending & Restore; 3 Offline Entitlements & Flavors; 4 Subscriptions & RTDN; 5 Play Integrity API; 6 App Signing & AAB Hygiene; 7 R8, Symbols & 16 KB / API 36; 8 Tracks, Vitals & Auto Backup; 9 Billing QA & Release CI; 10 Gallery, Decoder & Index (4 blueprints, 22-row decoder, 3 prompt templates, Top 8 Golden Rules).

Fit here: Pack 7 is the FFmpegKit AAR check (the Tagger's live 16 KB case is the prebuilt FFmpegKit AARs, not the NDK pin rule); Pack 6 is the signing shape (release falls back to debug keystore per AGENTS.md). Corrections: C3 — the book never states the billing-ktx Kotlin floor (2.2+); Tagger KGP 2.3.20 meets it. C5 — Feb 1, 2027 16 KB date VERIFIED against Google's official page-size guide — but Google has moved this date before, so re-check Play Console before release. C10 — versionCode is "1" (default). C11 — no release.yml in any repo's own workflows; no bundleRelease in any CI. C4 — Pack 9's CI gate is broken three ways, do not copy verbatim. C13 — Pack 4 (RTDN) and Pack 5 (Integrity server-decode) have no backend to run on. C12 — allowBackup="false" here (AndroidManifest.xml:30) — Pack 8's exclusion advice is moot here. Still holding: audit #3 NOT RECONCILED (9 MAJOR, 35 MINOR; SEC1/SEC2 CLOSED); W2-11 (Q2) + W2-16 (Q10) not built — fetch tripped execution-risk flag, needs Glenn's go-ahead; audit #4 queued behind the same go-ahead; M7 workflow fix still unpushed (token lacks workflow scope; patch at ~/workspace/tagger-prs/audit-fixes/m7-workflow.patch).

Decisions for Glenn: D2 signing route (upload key + CI secret vs Azure Trusted Signing ~$10/mo vs SignPath free for OSS — still open; no keystore exists anywhere); D3 release.yml adoption order (token-blocked, draft-from-here, Glenn applies).

Working notes (tuned to this repo): `~/workspace/research_notes/play-billing-release-master-handbook-notes.md` (338 lines) on Phoenix's side.

# Offline Document Publishing Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `offline_document_publishing_complete_masterbook_3_h06h.pdf` — Offline Document Publishing & Export (PDF, EPUB3, DOCX & Print) — Complete 10-Pack Masterbook, all 10 packs, 12 pp (A4; Pack 10 sits first in file order, 3 pp, then Packs 1–9 at 1 pp each). Packs: 1 Canonical Manuscript AST; 2 Android PdfDocument; 3 CSS Paged Media & Engines; 4 EPUB 3.3 Packaging; 5 OOXML .docx; 6 Trim, Bleed & Spine Math; 7 Fonts, 300 DPI & PDF/A; 8 Metadata & Bookmarks; 9 Preflight & Golden CI; 10 Gallery, Decoder & Index (4 architectures, 22-row decoder, 4 agent prompts, 10 Golden Rules).

Fit here: slice 3 (local export) is real, but atomicity is at the native layer, unverified from Dart. storage_client.dart exports (exportToLibrary :111, exportTextToDownloads :117, exportPhotoToPictures :182) are all MethodChannel calls; vault_backup.dart:81–84 wires exportSentinel/Vectors/Memory/Library. Packs 2 + 9 are the lens; the native side must be read before claiming crash-safety.

Decision for Glenn: D7 Tagger — native-layer export atomicity audit for slice 3?

Working notes (tuned to this repo): `~/workspace/research_notes/offline-document-publishing-master-handbook-notes.md` (382 lines) on Phoenix's side.

# CV / OCR / Drone Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `cv_ocr_drone_complete_masterbook_6_w2tp.pdf` — CV / OCR / Drone Complete 10-Pack Masterbook, all 10 packs, 12 pp (Pack 10 is 3 pp, Packs 1–9 are 1 pp each, cheat-sheet depth throughout). Packs: 1 On-Device Vision Runtimes (LiteRT, ONNX Runtime XNNPACK, MediaPipe, 16 KB ELF); 2 CameraX & Tensor Hygiene; 3 YOLO / RT-DETR, NMS & Track; 4 Offline OCR & Dewarping; 5 pHash/dHash & Forensics; 6 Low-Latency RTSP & Media3; 7 MAVLink & Tactical HUD; 8 Motion, Trail-Cam & Thermal; 9 Golden CI & Latency Budgets; 10 Gallery (4 blueprints, 22-row decoder, 3 prompt templates, Top 8 Golden Rules).

Fit here (Pack 5). Corrections, verified in code: C9 — Pack 5's EXIF rules land directly on Tagger B2. Tagger B2 re-verified at current lines (photos_screen.dart:120 → storage_client.dart:166 → StorageBridge.kt:350, :356 loadThumbnail FIRST, :360 fallback + rotation, :372 full-photo path) — and a SECOND loadThumbnail site at :512 (check which method owns it before claiming B2 closed). Pack 5's dHash is the burst-dedup shape for the photos grid. C1 — the book pins NO versions for anything; filled in live: CameraX 1.7.0 (Nov 18, 2026); Media3 1.11.1; ONNX Runtime 1.32.0; LiteRT 2.4.0; ML Kit bundled text-recognition 16.0.1; Tesseract Android 4.9.0. C7 — Zero RTSP in any repo. Pack 6 is greenfield everywhere.

Decision for Glenn: D7 Tagger B2 — force rotation on BOTH loadThumbnail sites (:356 and :512).

Working notes (tuned to this repo): `~/workspace/research_notes/cv-ocr-drone-master-handbook-notes.md` (625 lines) on Phoenix's side.

## v1.1 (5 Dec 2026) — Patched

- `cv_ocr_drone_complete_masterbook_v1_1_4_hh6b.pdf` — CV / OCR / Drone Complete 10-Pack Masterbook (v1.1 Patched), 12 pp, 1,365,687 bytes. Same 10 packs; the diff vs v1 is one substantive change plus metadata.

**FIXED in v1.1: C8** — the MobileCLIP license gate is now printed in the book itself: Pack 5's toolkit row reads "License warning: research-only weights — use Apache/MIT SigLIP/OpenCLIP for commercial apps", and the decoder row reads "MobileCLIP (research-only; use Apache SigLIP for prod) + sqlite-vec". The v1 correction is matched verbatim in substance.

**Nothing else changed.** Still wrong in v1.1: C1 — the `<pinned-bundled-version>` placeholder is STILL printed, still zero version pins anywhere (live pins stand: CameraX 1.7.0, Media3 1.11.1, ONNX Runtime 1.32.0, LiteRT 2.4.0, ML Kit bundled 16.0.1, Tesseract Android 4.9.0); C15 ("accuracy 2x" still printed); C16 (RTSP latencies unchanged); C18 ("80% battery" still printed); C19 (IoU ≥ 0.75 / CER ≤ 5% still template values; the `vision_pipeline` snippet unchanged); C20 (Hamming ≤ 8 decoder vs ≤ 5 / 6–10 tiers still inconsistent).

**Re-verified on current main (de0942a):** BOTH Tagger loadThumbnail sites re-confirmed — StorageBridge.kt:356 (photo path, rotation but no MMR fallback) and :512 (artwork path, MMR but no rotation); applyExifRotation at :480; legacy `android.media.ExifInterface` imports at ExifOrientation.kt:8, StorageBridge.kt:16. Decision D7 stands: force rotation on BOTH loadThumbnail sites.

Working notes (rewritten for v1.1, tuned to this repo): `~/workspace/research_notes/cv-ocr-drone-master-handbook-notes.md` (779 lines, was 625) on Phoenix's side.

# Multimedia / MediaStore / FFmpeg / Whisper Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `multimedia_mediastore_ffmpeg_whisper_complete_masterbook_6_g07d.pdf` — Multimedia Tagging, Android MediaStore, FFmpeg & On-Device Speech / Whisper Complete 10-Pack Masterbook, all 10 packs, 12 pp A4 (Pack 10 first, then Packs 1–9; real Title/Subject metadata, Author Gemini — no date/version). Packs: 1 Audio Tag Formats (ID3v2.3 vs v2.4, MP4 atoms, FLAC Vorbis, DJ-frame preservation); 2 EXIF, XMP & Privacy (ExifInterface 1.4.2, ACCESS_MEDIA_LOCATION, GPS strip); 3 Scoped Storage & MediaStore (`createWriteRequest()`, IS_PENDING, API 33–36 permissions); 4 Thumbnail Resilience (guarded `loadThumbnail()`, MediaMetadataRetriever fallback, OOM); 5 FFmpeg & ffprobe LGPL; 6 On-Device Whisper & VAD; 7 Cancellation & Delivery (`abort_callback` atomic JNI, single-flight Mutex, .tmp SHA-256); 8 Art, LUFS & Batch Safety; 9 Golden Fixtures & CI; 10 Gallery, Decoder & Index (4 blueprints, 22-row decoder, 4 agent prompts, 10 Golden Rules).

Fit here (strongest fit in the program): Pack 4 is the pre-written Tagger B2 work order, more precise than the CV book's version — B2 re-verified with precision: the photo path (`StorageBridge.kt:356` loadPhotoThumbnail) has rotation but no MMR; the artwork path (`:512` loadArtwork) has MMR but no rotation. Pack 10 Prompt 1 is the B2 work order verbatim: route all loadThumbnail call sites through one ThumbnailRepository with Size(512, 512) bounds, runCatching, MediaMetadataRetriever fallback, and (uri, dateModified, size) cache keys. Pack 3 is half-built: `exportPhotoToPictures` uses the IS_PENDING insert/write/flip pattern — but `createWriteRequest()` is missing everywhere (zero hits in any repo); that is the batch-tag-edit consent dialog, waiting to be built. Pack 2 contradicts current code: the Tagger still imports legacy `android.media.ExifInterface` in `ExifOrientation.kt:8` and `StorageBridge.kt:16` — migrate to AndroidX 1.4.2 (verified real, stable 3 Dec 2025). Pack 5's LGPL rule does NOT indict the Tagger — the repo is PUBLIC and GPLv3-licensed and ships FFmpegKit `full+gpl` deliberately (`pubspec.yaml:71`); the rule bites every other repo that ever adopts FFmpegKit.

Corrections, verified in code: C-M3 — B2 split across the two sites as above (rotation on one leg, MMR on the other). C-M1 — legacy ExifInterface imports (two files). C-M2 — IS_PENDING built, `createWriteRequest()` missing. C-M5 — FFmpegKit `full+gpl` is consistent with the GPLv3 license. C-M8 — line numbers drifted since the audio book: Whisper filter line now `speech_to_text.dart:131`, `_downloadWhisper` now `settings_screen.dart:1272`; model remains FP32 `base.en` (147,964,211 B) vs the book's Q5_1 ~60 MB target — whether the FFmpegKit `whisper` filter accepts Q5_1 is still unverified. E2 — NDK floor: r28+ here vs r27+ in the audio book; cite the flag (`-Wl,-z,max-page-size=16384`), not the version. E3 — StatFs disk check: 2x here vs 1.5x in the Local AI book (282 MB vs 212 MB for the 141 MB Whisper model). E4 — `detectPerformanceCoreCount()` is not a real Android API (pseudo-code). E1 — Golden Rule 10 is mis-numbered "0." in the book. C2 (overlap) — this book CORRECTS the audio book's n_threads=4 error: Pack 6 says n_threads = 2 for the Dimensity 6300 (2P+6E).

Decisions for Glenn: D1 build the central ThumbnailRepository? (Recommend yes — this is B2's fix, and it is small; Vision's `ThumbStore` + `PhotoThumbs` is the in-house reference.) D2 ExifInterface migration to AndroidX 1.4.2 (fold into the B2 PR). D3 `createWriteRequest()` batch consent (follow-up to D1 — Pack 3 + Pack 8 are one work order). D4 Whisper migration FFmpegKit filter → whisper.cpp JNI, or stay? D5 disk-space rule 2x vs 1.5x. D6 FFmpegKit build policy per repo: LGPL everywhere except the Tagger. D7 Q5_1 model swap — verify on device first. D9 `/` artist-splitting rule (add `AC/DC` to Sentinel fixtures). D10 loudness: tag ReplayGain (this book) vs normalize (media book) — recommend tag-only.

Working notes (tuned to this repo): `~/workspace/research_notes/multimedia-mediastore-ffmpeg-whisper-master-handbook-notes.md` (on Phoenix's side).

# Handbooks

## Offline Backup, Restore, Encrypted Portability & Schema Migration — Complete 10-Pack Masterbook

- **Source PDF:** `offline_backup_restore_encrypted_portability_complete_masterbook.pdf`
- **Size:** 1,299,748 bytes, 12 pages (A4)
- **Set:** #59 (Wave 4, book 4 of 5). Closes matrix gap #8: backup, restore & data portability (LexiForge X-M1).
- **Metadata:** Title "Offline Backup, Restore, Encrypted Portability & Schema Migration — Complete 10-Pack Masterbook", Subject "VACUUM INTO, Argon2id + AES-256-GCM, Android SAF, Atomic Staged Restore, Schema Upcasters & Golden CI", Author "Sovereign Engineering Masterbook Series", Producer pypdf. No date/version metadata.
- **Notes:** `~/workspace/research_notes/offline-backup-restore-portability-master-handbook-notes.md`

### Fit for Sovereign Tagger

Tagger ALREADY has full backup/restore — this book is hardening, not greenfield.

- `vault_backup.dart`: AES-256-GCM encrypted backup, passphrase mode (PBKDF2-HMAC-SHA256, 250k iterations) or Keystore-locked mode.
- Pack 1's manifest shape is the gap: no per-file manifest with SHA-256, no schema-version field in the archive.
- No staged restore / rollback: a corrupt or wrong-version archive is applied to live data with no rollback copy.
- Media files are NOT backed up — only the database/vault payload.
- PBKDF2 250k iterations is below OWASP's 600k recommendation (and below the book's Argon2id shape in Pack 3).
- The book's Pack 9 six-gate golden/fuzz restore CI suite has no equivalent in the Tagger.

### Corrections to the book

- **C1:** The book's size numbers are template values, not Glenn's repos — "137 MB lexicons, 141 MB Whisper weights, 140 MB models" describe no repo here. LexiForge's bundled lexicon.db is 0.19 MB; its GGUF models are 491 / 1,117 / 2,105 MB. The direction (rebuildable assets in `noBackupFilesDir`, never in backups) is right; the numbers are invented — do not quote them.
- **C2:** `allowBackup="false"` does NOT stop device-to-device transfer on API 31+ — that needs `data_extraction_rules`. Three repos have the hole (LexiForge, IndiOSINT, HuntingDog). Atlas has no `allowBackup` attribute at all (Auto Backup ON). MemoirForge is the model: `allowBackup="false"` + `fullBackupContent="false"` + `data_extraction_rules.xml` excluding everything.

### Decisions

- D1: adopt the Pack 1 manifest (per-file bytes + schema version + SHA-256) in `vault_backup.dart`?
- D2: staged restore with rollback copy (Pack 5) before touching live data?
- D3: PBKDF2 250k → 600k iterations, or Argon2id per Pack 3?
- D4: back up media files (content-addressed, Pack 7) or keep database-only and document it?
- D5: adopt the Pack 9 six-gate restore CI suite?

## Kotlin & Android — Complete 4-Pack Masterbook

- **Source PDF:** `kotlin_android_complete_masterbook.pdf`
- **Size:** 899,718 bytes, 13 pages (A4)
- **Set:** Kotlin & Android Cheat Sheets (4-Pack), "00 - Kotlin & Android Master Handbook (All 4 Packs)". Drive folder `1uyctEGLYVluZy5KKcU9XviEsKuHandqX`, file `13rMHRaGOuJjXcqfxjTNUMHnLbFAI3rQP`, md5 `3d0d12f258fe332a46ad51385b21f815` (verified against the download in this run).
- **Packs:** 1 Kotlin Core, Coroutines, Flow & Android Idioms; 2 Android Architecture, Room, Hilt, WorkManager & Lifecycle; 3 Gradle Kotlin DSL, Manifest, NDK 16KB, R8 & ADB; 4 Visual Gallery, Prompt-Builder & Index.

### Fit for Sovereign Tagger

Strongest language-level fit still open: the Tagger's entire Android embedding is Kotlin — `MainActivity.kt` plus ~15 bridge classes (`StorageBridge`, `CredentialVault`, `EmbeddingGemmaBridge`, `PcmRecorderBridge`, `AcrCloudBridge`, etc.). Audit findings TG-1/TG-2/TG-9 and the current reconciliation run's native fixes all sit in Kotlin files. No placed book covered the Kotlin language or the Android API surface before this one (Gradle/NDK covers build config only; Dart/Flutter covers the Dart side).

### Corrections to the book

- **C1:** Pack 3 states the NDK floor as r28+. That matches this repo (r28+ here vs r27+ in the audio book); cite the flag (`-Wl,-z,max-page-size=16384`), not the version, per the E2 rule.
- No QA D15 contradiction found in the book (no run-storage prescription).

### Decisions

- None open. No pin or home decision attached to this set.

## Python & API — Complete 4-Pack Masterbook

- **Source PDF:** `python_api_complete_masterbook.pdf`
- **Size:** 908,395 bytes, 13 pages (A4)
- **Set:** Python & API Cheat Sheets (4-Pack), "00 - Master Python & API Handbook (All 4 Packs Combined)". Drive folder `1Tqr7UjIAY7ar-6sDOoyz55tWtdMm7HjO`, file `1j9M5Ik8j2T4wYdkVYSbvV9Rv_YaWQxzv`, md5 `da3c0462828b83c1e8fcd822fafb09a5` (verified against the download in this run).
- **Packs:** 1 Python & FastAPI Routes, Pydantic v2 & Async; 2 Python APIs Auth, Databases, Streaming & Background Jobs; 3 Python APIs Testing, uv-ruff, MCP Tools & Pitfalls; 4 Python & FastAPI Visual Architecture Gallery & Prompt-Builder.

### Fit for Sovereign Tagger

Tagger embeds a Python 3.14 runtime via Chaquopy with four Python modules forming the download/metadata pipeline (`sovereign_yt.bridge`, `spider`, `updater`, `doctor`) plus pinned `mutagen`/`lyricsgenius`. No placed book covered the Python language or Python API usage before this one (Media/FFmpeg covers yt-dlp CLI behavior, not the Python bridge).

### Corrections to the book

- **C1:** The book is FastAPI-server oriented (routers, auth, background jobs as server patterns). The Tagger's Python is an embedded Chaquopy bridge, not a FastAPI server — use Packs 1–3 as API-design and async reference, not as a server to build.
- No QA D15 contradiction found in the book (no run-storage prescription).

### Decisions

- None open. No pin or home decision attached to this set.
- Scope note: this book is reference only. It does not authorize edits to `spider.py`/`updater.py` (PR-M blocked).
