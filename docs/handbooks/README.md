# FFmpeg + QA Master Handbooks (Dec 2026)

Reference sets handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app or its tests can read the same source.

- `ffmpeg_master_handbook_4_ai7q.pdf` — Media Processing & FFmpeg master set, all 4 packs (core pipeline/containers/codecs, audio/loudness/ID3/cover art, video filters/filter_complex/GPU/HLS, capstone)
- `qa_master_handbook_5_wxwl.pdf` — Testing & QA master set, all 4 packs (test pyramid/unit/doubles, integration/contract/DB/API, E2E/Compose UI/ADB/CI gates, capstone)

Fit: FFmpeg is this repo's core media layer (FFmpegKit queued executor, media probe/forensics, Whisper prep, YouTube bridge) — Pack 2 is the tagging/loudness/Whisper core, Pack 3 §3.4's concat rule is the YouTube-segment sync fix. QA: Python 86/86 is already Pack 1-shaped; D3/D4/D6 are Pack 2's "never mock SQL" rule verbatim; M2 Flat Curve is Pack 1's "assert observable outputs". Note: NVENC is inert here (Latitude CPU-only, Moto G no NVIDIA GPU) — h264_mediacodec is the on-device path; AV1 (libsvtav1) is UNVERIFIED in ffmpeg_kit_extended_flutter — don't promise AV1 output until confirmed present. Terminological tension: handbook "loudness" (EBU R128 mastering) vs Tagger "Flat Curve" (app DSP) — different things, keep them apart.

Working notes (tuned to this repo): `~/workspace/research_notes/ffmpeg-master-handbook-notes.md` and `~/workspace/research_notes/qa-master-handbook-notes.md` on Phoenix's side.

Note: the Git/CI-CD handbook set lives on sibling branch `docs/handbooks-git-cicd-2026-12-04` (PR #116) — if both land, the two README.md files need a one-line merge.
