# Codex Brain re-check — Sovereign Tagger — 8 Dec 2026 ~14:28 CST (fresh)

**Repo:** GhostMan612/sovereign_tagger. **Main:** `40dc9e9` (verified live at check start).
**Method:** Codex Brain single-repo mode (`~/workspace/custom-skills/masterbook-codex-brain/SKILL.md`), run directly, report-only — nothing placed, committed, or opened.
**Work dir:** `~/workspace/tagger-prs/codex-recheck-2026-12-08-2/` (Drive lists, 20 fresh PDF downloads, 20 fresh pdftotext extractions).
**Baseline:** the 03:20 CST re-check the same day (Drive 64 sets + 1 zip; 20 PDFs on main; 10/20 stale).

## Verdict: NEEDS-UPDATE (NEED-NEW: none)

## 1. Drive inventory — live, verified twice

"coding cheat sheets" folder (`1wQZPGownqldKEiP3wJ07ubO2k_02KszP`), listed twice at ~14:28–14:29 CST via `hatch_gws_cli drive files list`, both listings identical, `nextPageToken: null`.

- **Now: 67 items = 66 sets + 1 zip** (`sovereign_agents_and_skills_pack.zip`).
- **Baseline 02:30 CST: 65 items = 64 sets + 1 zip.**
- **Added since 02:30 (2), removed (0):**
  1. `ML Kit Barcode Scanning & CameraX QR Pairing (10-Pack Masterbook)` — does NOT belong on Tagger (no QR pairing / barcode scanning in Tagger's stack). It fills Call-Dad's residual gap (QR pairing for parent/child devices).
  2. `Three.js, WebGL/WebGPU & Virtual 3D Scenes (10-Pack Masterbook)` — does NOT belong on Tagger (no WebGL/3D scenes). It fills Pathfinder God's recorded no-set need (Three.js).
- No other Drive change since 02:30. Both new sets have homes elsewhere; neither is Tagger's.

## 2. Handbooks on main — 20 PDFs, byte-identical to the 03:20 check

`docs/handbooks/` on main `40dc9e9`: README + 20 PDFs (verified live via the recursive tree API, 14:27 CST).
All 20 PDFs were re-downloaded fresh from main and byte-compared (`cmp`) against the 03:20 check's copies: **20/20 IDENTICAL**.
Open handbook PRs: **0** (the only open PR is #190, EXIF photo fix — not a handbook PR).

Method note: the GitHub contents API returns an empty `.content` for files over 1 MB (first download attempt produced 20 zero-byte files). Re-downloaded via `raw.githubusercontent.com/.../40dc9e9/docs/handbooks/<file>` — 20 valid PDFs, 30 MB total.

## 3. Staleness pass — fresh pdftotext from the fresh downloads

Checked against the closeout decisions and `references/known-gaps.md`. Headline markers re-verified fresh from the live bytes (line numbers are from this run's extractions in `txt/`).

**STALE outright (3) — unchanged from 03:20, fresh evidence confirms:**
- **local_ai** — line 508 `http://127.0.0.1:11434/v1` (11434 presented as normal; canonical is 11450, which lines 547/1082 use — the book contradicts itself); line 583 `bge-small / nomic (384d)` vs line 1073 `Storing 768-dim float32 vectors`; line 565 `n_threads = 4` vs Dimensity 6300's 2 performance cores.
- **media_ffmpeg_ytdlp** — lines 97/213 `-1 dBTP` vs lines 484/493 `-1.5 dBTP` (contradictory true-peak values; D2 pin still open, Glenn's call); no FFmpeg version pin.
- **testing_qa v1.2** — line 1297 `Store runs in docs/qa/device_results.json` (D15-superseded: one JSON per run at `docs/qa/runs/<date>_<sha>.json`); line 667 coverage floor as a blocking `--covfail-under` gate (vs the ratchet patch); no D15 mention anywhere.

**STALE on 16 KB only (1) — revised from 03:20:**
- **android_sensors_gnss_camerax** — zero 16 KB hits fresh. BUT the 03:20 "API caps at 35" is overturned: lines 207/284/348 cover `Android 14–16` foreground services. So: stale on 16 KB only, not on API level.

**STALE on API 36 only (3) — revised from 03:20 (was 5):**
- **android_graphics** — caps at `API 33+` (lines 47/92/93/222/263/268); no API 34–36.
- **dart_flutter** — silent: zero hits for any API-level string (`targetSdk`, `compileSdk`, `API 3x`, `Android 1x`). Staleness is absence, not a wrong value.
- **cv_ocr_drone** — caps at `Android 15+` (line 412); no API 36.

**CURRENT (13):**
- The 8 from 03:20 carry (bytes identical): android_security_hardening (fresh: line 274 replaces deprecated EncryptedSharedPreferences; lines 337–338 PBKDF2 600k+ iters), git_github_actions, play_billing_release (fresh: line 216 `targetSdk = 36`, line 845 `defaultConfig { targetSdk = 36 }`), mcp_servers, offline_backup_restore, oss_licensing v1.1 (README errata mitigate), performance_profiling, offline_document_publishing.
- **4 revised to CURRENT on fresh range-form evidence** (the 03:20 string search for literal `API 36` / `targetSdk 36` missed version-name and range coverage):
  - **android_audio** — `Android 14–16` mic services (lines 6/48/77/132). Android 16 is API 36.
  - **multimedia_mediastore** — `Android 11+ (API 30-36)` (line 602), `API 33–36` (line 620).
  - **android_gradle_kts_ndk_16kb** — `Android 15/16` throughout (lines 125/1082/1112) + 16 KB ELF compliance and CI gate. Note: no explicit `targetSdk = 36` pin found (the one `targetSdk 30+` hit, line 1349, is about APK signing V1 rejection, not the app's pin); the pin lives in the Play Billing book.
  - **kotlin_android** — `API 34–36` (lines 194/787) + 16 KB JNI pipeline (lines 44/67/82/202).
- **python_api** — CURRENT as placed (hash-verified 03:20, byte-identical now). Note: no Chaquopy / Python 3.14-specific content found in it; Chaquopy specifics live in-repo, which is where they belong.

**Tally: 7 stale in some respect / 13 current (03:20 was 10 stale / 10 current). The 3 outright-stale books are unchanged.**

## 4. Held / unplaced (unchanged)

- Local AI + Testing/QA re-placement needs Drive rebuilds (held, unplaceable from here).
- Media/FFmpeg true-peak needs Glenn's D2 pin (open decision).
- Android Background Work load is Glenn's undecided call (on Drive, not placed).
- SQL & SQLite does NOT belong (no SQLite surface in Tagger; vault is SOV2 AES-GCM files).
- No stack need without a Drive set was found for Tagger.

## 5. Top 3 recommendations (unchanged from 03:20 — still the highest-leverage items)

1. Re-place Local AI with its 3 fixes (11450, 768-dim, n_threads 2) — needs a Drive rebuild, held.
2. Reconcile Media/FFmpeg true-peak — D2 pin, Glenn's call.
3. Update Testing/QA to D15 + ratchet coverage floor (Drive rebuild) + land a real QA run JSON for current main (Moto G leg; `docs/qa/runs/` still holds only the example template).

## 6. Claims

- All Drive counts, PDF byte-identity, and staleness markers above are **verified** fresh in this run (files in the work dir).
- The 03:20 verdicts carried forward rest on byte-identity of all 20 PDFs (verified `cmp`, 20/20).
- The 4 staleness revisions vs 03:20 rest on the fresh range-form greps quoted above, not on re-reading the old report.
- Hash verification vs Drive sources was NOT performed for the 18 pre-existing placed books (same as 03:20) — they remain **unverified** against Drive (not "current" in the hash sense); kotlin + python ARE hash-verified from their 03:20 placement and byte-identical now.
