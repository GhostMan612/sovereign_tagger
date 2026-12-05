# FFmpeg + QA Master Handbooks (Dec 2026)

Reference sets handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app or its tests can read the same source.

- `media_ffmpeg_ytdlp_complete_masterbook_9_87ry.pdf` — Media Processing, FFmpeg & yt-dlp Complete 10-Pack Masterbook, all 10 packs, 21 pp (FFmpeg core pipeline/containers/codecs; audio/loudness/ID3/cover art; video filters/filter_complex/GPU/HLS; yt-dlp core acquisition/formats; yt-dlp audio/playlists/chapters/tags; yt-dlp Python API/hooks; EXIF/ID3/Mutagen; subtitles/Whisper/waveforms; production pipelines/Media3/security; gallery/decoder/index)

This 10-pack SUPERSEDES the FFmpeg 4-pack previously on this branch (ffmpeg_master_handbook_4_ai7q.pdf, removed in this commit). Packs 1–3 are unchanged from the 4-pack; Packs 4–9 are new; Pack 10 is the revised gallery.
- `qa_master_handbook_5_wxwl.pdf` — Testing & QA master set, all 4 packs (test pyramid/unit/doubles, integration/contract/DB/API, E2E/Compose UI/ADB/CI gates, capstone)

Fit: FFmpeg is this repo's core media layer (FFmpegKit queued executor, media probe/forensics, Whisper prep, YouTube bridge) — Pack 2 is the tagging/loudness/Whisper core, Pack 3 §3.4's concat rule is the YouTube-segment sync fix. QA: Python 86/86 is already Pack 1-shaped; D3/D4/D6 are Pack 2's "never mock SQL" rule verbatim; M2 Flat Curve is Pack 1's "assert observable outputs". Note: NVENC is inert here (Latitude CPU-only, Moto G no NVIDIA GPU) — h264_mediacodec is the on-device path; AV1 (libsvtav1) is UNVERIFIED in ffmpeg_kit_extended_flutter — don't promise AV1 output until confirmed present. Terminological tension: handbook "loudness" (EBU R128 mastering) vs Tagger "Flat Curve" (app DSP) — different things, keep them apart.

New in the 10-pack: yt-dlp Packs 4–6 (grabber format discipline — PR #90's -S lesson; bridge.py shape; SSRF guards), Pack 7 EXIF/ID3 (mutagen tag-only writes), Pack 8 subtitles/Whisper (subtitle fetch is cheaper than Whisper B1), Pack 9 production/security (M1 heavy-op guard shape — Pack 10 Prompt 3 is effectively a pre-written M1 work order).

Working notes (tuned to this repo): `~/workspace/research_notes/ffmpeg-master-handbook-notes.md` (1,343 lines) and `~/workspace/research_notes/qa-master-handbook-notes.md` on Phoenix's side.

Note: the Git/CI-CD handbook set lives on sibling branch `docs/handbooks-git-cicd-2026-12-04` (PR #116) — if both land, the two README.md files need a one-line merge.
