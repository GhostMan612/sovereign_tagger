# Verification record — handbook updates, 9 Dec 2026

Repo: GhostMan612/sovereign_tagger. Main at start: f6e11b6e95afe8b2aceff7a01167f7befbf818d1 (verified live).
Only open PR: #190 (Aves EXIF, device-gated — untouched).
Drive folder "coding cheat sheets" 1wQZPGownqldKEiP3wJ07ubO2k_02KszP.

## Job 1 — set verification (verified)

All 33 files (3 sets x 11: complete + 9 chapters + capstone index) downloaded fresh
from Drive live via `hatch_gws_cli drive files get --params '{"fileId": ..., "alt": "media"}'`
and md5-verified against the Drive listing: 33/33 OK, 0 bad. (Note: `drive files
download` writes 0-byte files on this CLI — use `files get` with alt=media.)

Structure, verified in all three sets:
- 9 chapters x 1 page + capstone 3 pages = 12 pages = complete PDF's 12 pages.
- Extracted-text line sums match EXACTLY (graphics 144+81=225; gradle 148+73=221;
  mcp 155+81=236). The complete PDF IS the full set in one file.
- The "thin extraction" (221-236 lines vs 1,569-1,695 for placed books) is a
  pdftotext artifact: the new PDFs use Type 3 fonts (custom-encoded Inter) and
  no raster images. Content is real vector-drawn cheat sheets, 1 page per pack.
- DECISION: place the complete PDF (00) per set — the existing one-PDF-per-set
  pattern. Chapters verified as evidence, NOT placed (contained in the complete).

### Graphics v1.1 — folder 13Sx-LBZ6nSiHJUhk5jP7udIPDs9_RP3J
- Complete: 00_Android_Graphics_Filament_Lottie_Compose_API36_v1.1_Complete_10_Pack_Masterbook.pdf
  id 1DWg6oWQifw-3dqI5vgVge-RHBk1BGJMq, 1,249,429 B, md5 95252c82da8e08ed2aa6c08338c66866.
- Markers (complete PDF): 18 "API 36" (vs 0 in placed), 22 "16 KB". Ch01 alone: 3 "API 36".
- Old corrections NOT verifiably fixed in v1.1 extracted text: metrics-performance
  pin (0 hits), decoder rows (only capstone "Quick-Peek decoder"), shared-element
  bug (0 hits). README keeps the superseded edition's corrections as history.

### Gradle v1.2 — folder 1r6o5Riwad5wOVJjLRosNwVHyRir3K6S5
- Complete: 00_Android_Gradle_KTS_NDK_16KB_v1.2_Complete_10_Pack_Masterbook.pdf
  id 1nFeqm5RCePpGjuZpA1cvJ_yC2bQECYqO, 1,349,082 B, md5 69b3c62f09564c96efbbf9b255f396ed.
- Markers (complete PDF): 3 "API 36", 17 "API 35", 49 "16 KB" occurrences (46 lines),
  18 "NDK r28", 3 "R8 Full Mode", 3 Signing/Reproducible hits.
- Ch01 deadline table verified in text: 16 KB mandatory Nov 1 2025+, API 35 (Aug 2025)
  -> API 36 (Android 16), compileSdk = 36 / targetSdk = 35 or 36.
- Old corrections FIXED in-book: ch06 "Pack 6 CI Fix (No gawk)" replaces strtonum()
  with python3 + int(tok,16); ch01 carries an explicit "v1.2 Errata Fix (Pack 6 CI)"
  note; ch09 "40-Char SHA CI Pins" pins every action to an immutable 40-char SHA.

### MCP v1.1 — folder 11qdwjNRAxOuTOIudf3v1oYZfrSouq1mH
- Complete: 00_MCP_Servers_Local_Tool_Bridges_v1.1_Complete_10_Pack_Masterbook.pdf
  id 1Y1C7x34192oC2xHlaqRfezo8I3nYi1Vu, 1,308,324 B, md5 57b5361d1184b764f1100c1052a33d69.
- Markers (complete PDF): 5 "11450" (vs 1 in placed), 18 "SDK v2", 29 "127.0.0.1".
  Ch01: 4 "SDK v2"; ch05: 2 "11450".
- Old caveat (Pack 2 FastMCP templates don't apply verbatim): 0 "FastMCP" hits in
  the new text — neither confirmed nor denied; README keeps the caveat.

## Job 2 — placement (COMPLETE, verified live)

Main f6e11b6e -> aad5971d. All three merged under the standing rule (CI green on
head + mergeable clean; draft ready first via `gh pr ready`; squash-merge;
branches auto-deleted on merge, ref 404s verified — no separate prune needed).

### PR 1 — Graphics v1.1: #212 MERGED b115b36e105dff96f66dfb256888926a31df69a6
- Head fe32f537771c14131b7ca977dadca8ecb9179812 (base f6e11b6e). New PDF blob
  69023d68, README blob d172b977, old file deleted. Verified on main.
- CI: first build run failed on the known pre-existing flake
  (tab_grabber_download_tasks_test.dart "canceled download drops the task",
  1098 passed / 1 failed; run 48316621231). One job re-run went green
  (build pass 3m26s, job 148350182080). Note: docs-only PRs run ONLY the
  dart.yml build job — android-native.yml is path-filtered to android/**,
  lib/**, assets/**, pubspec.yaml/lock, so no Android jobs trigger.

### PR 2 — Gradle v1.2: #213 MERGED 15b73cf9c903bfece54380fc283f223c726fa66f
- Head 384641a1537326c1e6e0fa74eac99385d606495c (base b115b36e). New PDF blob
  c2d5fc6d, README blob cd031587, old file deleted. Verified on main.
- CI: TWO consecutive failures on the same flake test (run 48318451173,
  1098/1 each), then the 2nd re-run passed (build 3m31s).

### PR 3 — MCP v1.1: #214 MERGED aad5971dd9eea08ce17949784c161d6bc5c7c779
- Head f82d1acfd27d0a618e08dc4286a5488da50c562f (base 15b73cf9). New PDF blob
  2fb1d390, README blob 7b302b59, old file deleted. Verified on main.
- CI: FOUR consecutive failures on the same flaky file (run 48321021614):
  attempt 1: both tab_grabber tests failed (1097/2); attempt 2: both failed
  (1097/2); attempt 3: only "canceled" failed (1098/1); attempt 4: only
  "retry" failed (1098/1); attempt 5 (4th re-run): PASS (build 3m24s).
  The two tests flap independently — each run fails 0, 1, or 2 of them.

Final main aad5971d: 20 PDFs (17 unchanged + 3 new), README 7b302b59, all three
old files absent, all three branches 404, open PRs #190 only.

## Left / resume points
- #190 only open PR (device-gated; untouched throughout).
- tab_grabber_download_tasks_test.dart flake is now SEVERE: 8 CI failures
  across #212/#213/#214 today (plus 2 main Dart failures). The cancel/retry
  async paths need a real fix — a code job, not a placement job. Evidence:
  runs 48316621231, 48318451173, 48321021614; main Dart runs today:
  48320895955 success, 48318333278 failure, 48314149891 failure.
- No execution-risk flag tripped anywhere in this run.
- The re-check report itself was NOT placed (workspace-only; needs its own go-ahead).
- Still held (unchanged): Local AI + Testing/QA Drive rebuilds; Media/FFmpeg D2 pin.
