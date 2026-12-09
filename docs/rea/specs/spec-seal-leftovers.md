# Spec — Seal leftovers: cookie harvest, PR #202/#204 Dart wiring, progress parsing verdict (spec only, no PR)

- **Date:** 8 Dec 2026
- **Status:** SPEC ONLY — no code built, no PR placed.
- **Source:** Seal REA pass 2, `track1-seal.md` §4.1/§4.3/§4.6 D-1/D-2/D-5.
- **Tagger base verified against:** main `5368f2e2` (8 Dec 2026; PR #202 merged).

## 1. Cookie harvest (WebView login → cookies.txt) — DEVICE-GATED, spec only

### What is already on main (verified live)

- File-import path exists and works: `tab_grabber.dart:237-332`
  (`_cookieFilePath()` → app-dir `cookies.txt`,
  Netscape-format validation on import, `_cookiesInstalled` flag,
  `cookiefile` passed to the bridge in `_downloadOptions` and to
  `searchMedia`/`getFormats`). `bridge.py` honours `cookiefile`
  in `_base_opts` and in the download probe.
- No WebView harvest exists: no WebView login, no CookieManager
  read, no Chromium `Cookies` DB read anywhere in the Kotlin layer.

### Design (to build on device)

Port Seal's 7-step pipeline (`track1-seal.md` §4.1) with the four
fixes the pass proved necessary:

1. **Login in an in-app WebView** (JavaScript + DOM storage on,
   third-party cookies accepted). Capture the WebView's UA string
   into prefs so the later `--add-header User-Agent:` matches the
   browser that actually logged in (Seal `WebViewPage.kt:141`).
2. **Flush** `CookieManager.getInstance().flush()` before the read
   and when the cookie-settings page opens.
3. **Direct SQLite read** (best-effort, keep the file-import path
   as the fallback): `OPEN_READONLY` on
   `app_webview/Default/Cookies`, table `cookies`, projection
   `host_key, expires_utc, path, name, value, is_secure,
   is_host_only`. Column access must be `getColumnIndexOrThrow`
   (schema drift = hard failure, caught into a `Result.failure` —
   never a crash). No `WHERE`, but see fix (c) below.
4. **Serialise** to Netscape `cookies.txt` (7 tab-separated fields)
   with a field-count-safe joiner (Seal's `connectWithDelimiter`
   drops blank fields — a cookie with an empty value would shift
   fields and produce a malformed line; fix it).

Fixes vs Seal (all verified deviations, §4.1 D1–D6):

- **(a) Convert the expiry.** `expires_utc` is microseconds since
  1601-01-01; Netscape wants Unix seconds:
  `(expires_utc - 11644473600000000) / 1_000_000`. Seal writes the
  raw value and only works by accident (far-future date); session
  cookies (`expires_utc = 0`) stay `0`.
- **(b) `includeSubdomains` per-cookie.** Read `is_host_only`:
  host-only → `FALSE`, else `TRUE`. Seal hard-codes TRUE.
- **(c) Filter by the profile's domain.** Seal exports every cookie
  from every site in that WebView into one file (privacy note D3).
  Tagger's profiles carry a URL — filter the DB read by domain.
- **(d) Files-dir location, not `cacheDir`.** The OS can evict
  `cacheDir` mid-session (Seal D6); the startup refresh only
  re-creates it at startup. Use the app files dir, same as the
  current import path.
- **(e) Refresh triggers:** every app start (silent `getOrNull()`
  skip on failure — a stale file is used, never a crash screen),
  on entering the cookie settings page, after edit/clear, and on
  export. Do NOT refresh mid-download; consider an explicit
  refresh-on-download-attempt or a staleness check as a follow-up
  (Seal gap §6.6: a mid-session login is not picked up until
  restart or page re-entry).
- **(f) Dead code warning:** Seal's `generateNewCookies` /
  `CookieProfile.content` are dead — profiles are URL bookmarks,
  the material lives in the WebView DB + `cookies.txt`. Do not
  reintroduce a second cookie store; there is one file.

### What it needs to proceed

- **Device (Moto G):** WebView login flow, CookieManager flush
  timing, the Chromium `Cookies` DB path/schema on the device's
  WebView version, and a real YouTube login → download round-trip.
  None of this is verifiable on this VM (no Android SDK; CI
  adjudicates Kotlin compilation only, not WebView behaviour).
- **No Glenn decision** beyond the existing cookie-import posture
  (already approved); the domain filter uses the profile URL the
  user already supplies.

### Non-goals / do-not-copy

- Do NOT copy the verbatim Chromium-epoch expiry, the hard-coded
  `includeSubdomains = TRUE`, the unfiltered export, the `cacheDir`
  location, or the startup crash-report path on write failure
  (Seal `App.kt:90-98` — a `cookies.txt` write failure at startup
  can surface the crash-report activity).
- Do NOT copy NewPipe's reCAPTCHA-solve flow as a token harvest for
  yt-dlp (track9 finding 5 boundary). Tagger's cure is the user's
  own cookie import, full stop.

## 2. Dart wiring for PR #202 (bridge options) — follow-up, small

PR #202 (`bridge.py`, merged as `5368f2e2`) added three opt-in
bridge capabilities with zero behaviour change when the options are
absent. The Dart side does not pass them yet:

- `tab_grabber.dart` `_downloadOptions`: add `formatPreset` /
  `formatSorter` / `maxResolution` / `av1Hardware` and
  `downloadArchive` keys. `av1Hardware` comes from a
  `MediaCodecList(REGULAR_CODECS)` probe in Kotlin
  (`video/av01` + `isHardwareAccelerated`, SDK ≥ 29 — Seal
  `DownloadUtil.kt:987-1004`), re-probed per cold start, never
  cached forever (Seal caches the probe in prefs forever; a device
  that gains AV1 decode via an OS update keeps the stale `false`).
- **Decisions owed (Glenn's call):** default preset
  (compatibility vs quality), archive on-by-default vs opt-in,
  archive file location (files dir, not cache dir).
- Dart: surface `already_downloaded` distinctly in the grabber UI
  (the typed payload already carries `error_code` + remedy; today
  it renders through the generic error path).
- No new channel method is needed — the options ride the existing
  `downloadMedia` `optionsJson`.

## 3. Dart wiring for PR #204 (download-task model) — follow-up

PR #204 (open draft) adds `lib/core/download_task.dart` + tests.
Wiring (not in the PR):

- `tab_grabber.dart` adopts `DownloadTask` / `DownloadTaskStore`
  (replacing the in-memory `_jobs` map); restore-on-startup calls
  `load()` (which already demotes); the store is saved on every
  snapshot change. Store directory: application documents dir via
  `path_provider` (the model takes a `Directory` so it stays
  unit-testable).
- Foreground-service lifetime rule (Seal D-5): the download service
  lives exactly while active-task count > 0. A configured-but-
  waiting task (`ReadyWithInfo`) does **not** hold the service in
  Seal V2 — decide whether Tagger follows V2 or V1 (V1 also holds
  on `state != Idle` / quick-download count) and record it.
- Cancellation via the id → handle registry with the stale-entry
  lesson (always clean the mapping on every exit path — Seal B3:
  `destroyProcessById` leaves a stale entry when the process is
  already dead, so a later task with the same id throws
  "Process ID already exists"). In Chaquopy the "handle" is a
  cancellation flag / thread interrupt; the contract ("cancel is
  not an error, idempotent") transfers, the mechanism is Tagger's
  own (Seal gap §6.3).

## 4. Progress parsing (HH:MM:SS ETAs) — VERIFIED NOT NEEDED

- **Verdict: no build.** Seal's progress regexes
  (`StreamProcessExtractor.kt:16-18`) parse yt-dlp stdout and the
  ETA regex is MM:SS-only — `ETA 1:02:33` mis-parses as 153 s
  instead of 3753 s (track1 §4.6 D-1). That failure mode **does not
  exist in Tagger**: `bridge.py` `download()` uses yt-dlp Python
  `progress_hooks`, which deliver `eta` as integer seconds
  (`d.get("eta")`) and `downloaded_bytes`/`total_bytes` directly.
  Verified by grep over live main: no `\[download\]` regex, no ETA
  regex in `bridge.py`, `ytdlp_client.dart`, or `tab_grabber.dart`.
  The last-value-retention rule (fields initialise to -1, never
  flicker back to 0) is already the shape of the hook payload
  (`eta: d.get("eta") or 0`). Nothing to port; do not introduce a
  stdout parser where the hook already supplies typed values.
- The one Seal progress lesson that *does* transfer and is already
  honoured: **never persist resolved stream URLs** (NewPipe
  finding 8: 5-minute TTL — googlevideo URLs carry expiring
  signatures). Tagger re-resolves at download time; the taxonomy
  test `test_no_stream_url_is_persisted_in_module_state` guards it.
