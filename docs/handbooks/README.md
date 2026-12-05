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
