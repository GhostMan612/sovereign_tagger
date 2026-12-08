# Sovereign Tagger — Adversarial Deep-Audit #4 (Full Restart, 17 Lenses)

**Head audited:** `de0942a` — `test(audit3): Whisper download flow widget test via injectable seam (Q4) (#131)`
**Date:** 5 Dec 2026 (~17:00–18:00 UTC synthesis; tracks ran 5 Dec 2026)
**Auditors:** coordinator + 6 read-only tracks (T1 regression verification, T2 security lens, T3 media lens, T4 UI/perf lens, T5 data/CI/QA lens, T6 MCP/Ghost lens)
**Lenses applied (17):** Performance Profiling, MCP Servers & Agent Orchestration (#21), FFmpeg 10-pack, Gradle/NDK/16KB, Android Audio/Oboe/Whisper, Sensors/GNSS/CameraX, Android Graphics, Dart/Flutter 10-pack, Git/CI-CD 10-pack, Android Security 10-pack, Local AI 10-pack, Offline Document Publishing, CV/OCR/Drone v1.1, Play Billing & Store Release, OSS Licensing/SBOM (PR #144), Multimedia/MediaStore/FFmpeg/Whisper (PR #145), MCP Tool Bridges/Multiagent (short load, no PR)
**Prior audits:** #1 (4 Dec 2026, main `64a0f678`, NOT RECONCILED) → safe batch #97–#101; #2 (4 Dec 2026, main `f74c027`, NOT RECONCILED) → wave-1 PRs #102–#115; #3 (5 Dec 2026, main `5ae526a`, NOT RECONCILED, 9 MAJOR / 35 MINOR) → wave-2 PRs #118–#131, all merged except W2-11 (Q2) and W2-16 (Q10), which were NOT built — blocked awaiting Glenn's go-ahead on an execution-risk flag. This audit verifies those merges hold, then hunts ONLY for what the new lenses add plus anything the merges introduced. It does NOT re-audit what audits #1–#3 closed.
**Notes read:** `~/workspace/research_notes/` — all 17 lens notes (perf, mcp-servers, ffmpeg 1,343 lines, gradle-ndk, audio-oboe-whisper, sensors, android-gfx 1,697, dart-flutter 1,134, git-cicd 1,320, android-sec 1,914, local-ai 1,509, offline-doc-publishing 382, play-billing 338, oss-licensing 358, multimedia 387, mcp-tool-bridges 605, cv-ocr-drone 779 v1.1).

**Open PRs at audit time (accounted for, not flagged):** handbook-docs drafts #116, #117, #132–#145 (incl. #139 Android Sec, #140 Local AI, #141 Play Billing, #142 Offline Doc Publishing, #143 CV/OCR/Drone v1.1 Patched, #144 OSS Licensing, #145 Multimedia). All docs-only. None touched by this audit.

**Method note — verification limits (stated, not worked around):** No Flutter/Dart toolchain exists on this VM, so the Dart suite, `flutter analyze`, and all on-device behavior are **unverifiable here** — nothing below claims them. Python tests were **not re-run in the synthesis pass**: a coordinator `exec` traversing `~/workspace/tagger-prs/audit4` + `~/workspace/tagger-prs/audit3-fixes` worktrees tripped a runtime execution-risk check during synthesis (see §11); per the standing flag rule the coordinator stopped all exec/git/test activity inside repo content immediately and verified the remaining claims by plain file viewing only (`muse.read`). Standing Python evidence: **116 tests, OK, verified independently 3 times on 5 Dec 2026** (Track 1). Tracks 2 and 3 reported no flag trip on their own reads. Track report provenance: T2 and T3 full texts are saved at `~/workspace/tagger-prs/audit4/track-reports/track2-security.md` and `track3-media.md`; T1/T4/T5/T6 detail below is per the coordinator's session record of their delivered reports (their full texts were not persisted to disk before context compaction — the file:line evidence quoted for them is as delivered, and the coordinator spot-checked the headline items listed in §7).

---

## Verdict: NOT RECONCILED — do not green-light

- **7 new MAJOR, 32 new MINOR, all new to this audit. 0 Blockers.**
- New Majors: T3-MAJ1 (B2 with precision — no central ThumbnailRepository), T4-M1 (zero frame telemetry), T4-M2 (no golden tests), T4-M3 (wave painter without RepaintBoundary), T6-M1 (no golden tool-selection eval for the Ghost surface), T6-M2 (model downloads have no read timeout), T6-M3 (Whisper transcribe has no async `job_id` shape).
- Still open from audit #3 (not new, not re-counted): **6 MAJOR** — C1–C4 (all workflow-gated, Glenn-applies) and Q2 + Q10 (builds W2-11/W2-16 still not built, awaiting Glenn's go-ahead). Plus carried minors C5–C9 and standing decisions S9/S15.
- Track 1 (regression verification): **all landed audit-2/3 fixes HOLD except one PARTIAL** — Q8 (limit clamp explicitly deferred by the #128 builder, documented in the test file; re-filed here as T5-Q8R). SEC1/SEC2 hold CLOSED.
- The security lens closes nothing new but re-files S12 as still open and adds N1–N6; the media lens finds the B2 Major with precision and 9 minors; the UI/perf lens finds 3 Majors + 9 minors; the data/CI/QA lens confirms C1–C4 still open and Q1/Q3/Q4/Q5/Q7/Q9 closed by the wave-2 merges; the MCP/Ghost lens finds 3 Majors + 3 minors and narrows B1 further.

**What would change the verdict:** (1) the 7 new Majors fixed via the PR plans in §8 (T3A, T4A, T4B, T6A, T6B, T6C, T3C-read-timeout half); (2) C1–C4 applied by Glenn (workflow-gated — M7 patch exists, still unpushed); (3) W2-11 (Q2) and W2-16 (Q10) built once Glenn gives the go-ahead; (4) the new minors built per §8, T5-Q8R's limit clamp included; (5) the device checks in §10 run on Glenn's side where they gate acceptance (B2 rotation, Whisper resume, OQ1–OQ4); (6) host gate + Moto G smoke for the merged wave-2 PRs #118–#131, still outstanding.

---

## §1 — Track 1: Regression verification of the landed audit-2/3 fixes

Head verified by all tracks: `de0942a`, did not move. (Caveat: the main clone `~/workspace/tagger-prs/sentinel-slice3/repo` is checked out on branch `fix/audit2-m4-base` at `ad0e6dd`, NOT main — tracks audited `origin/main` via the detached read-main worktree at `~/workspace/tagger-prs/audit4/worktrees/read-main`, read-only; nothing edited, no rebase.)

### Holds (verified with file:line evidence by the track)

- **PR-A–N-small, M1, B1 (narrowed, see §6), B2 (see T3-MAJ1 — the fix holds in the form landed; the precision gap is the new finding), M4, PR-L SEC residuals, W2-1–W2-15 except W2-11/W2-16:** all HOLD on `de0942a`.
- **SEC1/SEC2: CLOSED, holds.** Zero live-code hits for `0x53`, `LEGACY_PHASE38_SECRET`, or any XOR fallback (Track 2 re-verifies, §2). Boot sweep present (`lib/main.dart:32`).
- **Python suite: 116 tests, OK** (verified independently 3 times, 5 Dec 2026; up from 92 in audit #3 — the +24 are the wave-2 Python tests). Not re-run in the synthesis pass — see the method note above.

### Q8 — PARTIAL (re-filed as T5-Q8R, Minor)

The `limit` clamp was explicitly deferred by the #128 builder and documented in the test file. A huge `limit` still passes unclamped into `ytsearch{limit}:` (`bridge.py:405-416` — coordinator re-verified by read: `target = f"ytsearch{limit}:{query}"` with `limit` interpolated raw, no validation). Filed as new Minor T5-Q8R in §5; the clamp decision is the builder's/documented one to make (clamp `limit` to 1–50 in `search_media`, per the W2-14 note).

---

## §2 — Track 2: Security lens — 0 new MAJOR, 10 new MINOR (S12 re-filed, S13/S14 residuals, S6 Python half, N1–N6)

Full track text: `~/workspace/tagger-prs/audit4/track-reports/track2-security.md`.

### (a) Audit-3 findings — verification on de0942a

| ID | Verdict | Evidence |
|---|---|---|
| SEC1/SEC2 | **CLOSED — holds** | Zero live-code hits for `0x53`, `LEGACY_PHASE38_SECRET`, XOR fallback. Remaining hits are docs correctly annotating removal (`SECURITY.md:65-66`, `.blueprints/CURRENT_STATE.md:122,127,133,139`, `ROADMAP.md:472,483`, `SESSION_HANDOFF.md:397,411`, `README.md:309`) + rejection-test fixture `test/backup_crypto_test.dart:23`. Boot sweep `lib/main.dart:32`. Keystore AES-256-GCM, StrongBox→TEE (`StorageBridge.kt:77-89`). |
| S2 | **HOLDS** | `network_security_config.xml` exists (`cleartextTrafficPermitted="false"`, no debug-overrides); manifest `networkSecurityConfig` + `usesCleartextTraffic="false"` (`AndroidManifest.xml:32-33`). Caveat: Dart `HttpClient` ignores `network_security_config` — real enforcement is app-layer and holds at all 6 call sites. Zero `http://` in `lib/`. |
| S3, S4, S5, S10 | **HOLD (PR #124)** | New `lib/core/secure_redirect.dart` (`requireSecureRedirectUri`, `bearerTokenForHost`, `openFollowingSecureRedirects`, max 10 hops). S3: `embedding_model.dart:334-348` re-attaches HF Bearer only via `bearerTokenForHost` (coordinator re-verified by read). S4: `whisper_model.dart:68-105`, `whistle_model.dart:61-64` use the secure loop + SHA-256 install. S5: `dart_spider.dart:281-300`. S10: `cloud_pcloud.dart:177-196` (`*.pcloud.com` allowlist, https:443 only). Tests: `test/cloud_host_security_test.dart`. |
| S7 | **HOLDS** | `proguard-rules.pro:98-112` strips `Log` v/d/i/w/e/wtf; `build.gradle:152` `minifyEnabled true` (shrinkResources deliberately false, `:157-169`). Dart: 87 `debugPrint` sites (no-op in release), **zero** bare `print(` in `lib/`; no token/cookie/secret values in any log line. |
| S8 | **HOLDS** | `cookies.txt` excluded in both extraction-rules files; lives in `getApplicationSupportDirectory()` (`tab_grabber.dart:239`, `ghost_world.dart:409` → `filesDir`); `allowBackup="false"` anyway. Plaintext-at-rest remains as the accepted residual. |
| S11 | **HOLDS** | `spec.clearPassword()` in `finally` — `StorageBridge.kt:108-112`. |
| S13 | **PARTIAL HOLD (residual, Minor)** | #122 fixed `SECURITY.md` + `.blueprints/*`. Residual: `.opencode/agents/sovereign-library-widget.md:87,107` still describe Backup/Restore as "XOR `0x53` encrypted JSON" / "XOR `0x53` encryption" as if live (coordinator re-verified by read — `:87` "Backup/Restore (XOR `0x53` encrypted JSON)", `:107` "XOR `0x53` encryption"). Docs-only, but agent-facing — a coding agent could re-add XOR from it. |
| S14 | **PARTIAL HOLD (residual, Minor)** | Registry entry exists (`doctor.py:51`, `doctor_state.dart:41,62`, tests `test_doctor_registry.py:74-96`). **Not wired:** `migrateLegacyTokens` still swallows per-key failures into a `debugPrint` (`secret_store.dart:52-54` — coordinator re-verified by read); `main.dart:32-35` reports only successes (coordinator re-verified by read); `diagnose()` matches the signature against a pasted log string — and `debugPrint` is a no-op in release, so the signature can never fire from a release logcat. The entry is dead in production. |
| S12 | **OPEN (re-filed, Minor)** | `lib/screens/tagger_web_screen.dart`: no `dispose()` override — no cookie/cache clear on close, WebView session persists indefinitely; `onPageStarted`/`onPageFinished` (`:74-97`) record the URL but never re-validate it, so a server redirect to an off-allowlist host can load unchecked if it bypasses `onNavigationRequest`. (JS is `unrestricted` at `:67`, but zero `addJavaScriptChannel` hits — no JS bridge exists.) Coordinator re-verified by read: `initState` at `:44`, no `dispose()` override; `:74-97` record-only handlers; initial `_isApprovedHost(widget.uri)` check only. |
| S6 | **PARTIAL (Dart holds, Python open, blocked)** | Dart holds: server-supplied Genius URL validated via `requireSecureRedirectUri` (`dart_spider.dart:656`). Python open: `spider.py:_get` (`:35-41`) uses `urllib.request.urlopen` with default redirect-following and no validation; artwork fetch at `:468` takes a server-supplied URL. No auth header rides `_get`, so exposure is limited to fetching attacker-influenced bytes/cleartext — but it is unaddressed because `spider.py` is under the execution-risk flag. Goes to the local-model spec, not a PR here. |
| S9, S15 | **STANDING (Glenn's call; not re-filed as buildable)** | S9: `cloud_pcloud.dart:77` still sends the token as the `auth` query param — pCloud API design, no header alternative. Accept-or-document stands. S15: zero `FLAG_SECURE` hits repo-wide. Scope is Glenn's call; not built. |

### (b) New-lens findings

| ID | Severity | Finding |
|---|---|---|
| N1 | MINOR | **pCloud OAuth uses deprecated implicit flow + unverified custom scheme** (Android Sec Pack 8, row 18). `cloud_pcloud.dart:45-52` builds the authorize URL with `response_type=token` (coordinator re-verified: `_tokenFlow = 'token'`, `cloud_pcloud.dart:24`); `settings_screen.dart:193` opens it via external-browser `ACTION_VIEW` (`MainActivity.kt:464-473` — compliant with "never WebView for OAuth", but not Custom Tabs); redirect is `sovereigntagger://pcloud` (manifest VIEW filter; validated at `MainActivity.kt:99-100` and `parseAuthRedirect`, `cloud_pcloud.dart:57-76`), token in the URL fragment, scheme claimable by any installed app. Good: `client_id` is user-entered BYOK, no embedded client secret. Fix shape: authorization-code + PKCE (S256) via Custom Tabs + verified `https` App Link (`autoVerify` + `assetlinks.json`); verify pCloud PKCE support first. **Glenn-side dependency:** changing the redirect URI requires updating the pCloud app registration for the user-owned client ID. |
| N2 | MINOR | **No user-auth binding on Keystore vault keys** (Pack 4, new scope). StrongBox→TEE key generation holds (`StorageBridge.kt:77-89`), but no `setUserAuthenticationRequired`, no `BiometricPrompt`/`CryptoObject` anywhere — the vault relies on device lock alone. Fix shape: `setUserAuthenticationParameters(0, AUTH_BIOMETRIC_STRONG)` + `setInvalidatedByBiometricEnrollment(true)` + `BiometricPrompt.CryptoObject` gate on vault unlock, with StrongBox→TEE fallback. **Glenn's call** whether the vault needs a Class 3 gate at all — do not build without it. |
| N3 | MINOR | **Tapjacking controls absent** (Pack 6 §6.2, new scope). Zero `setHideOverlayWindows` / `filterTouchesWhenObscured` hits. Fix shape: in `MainActivity.onCreate`, `window.setHideOverlayWindows(true)` + `window.decorView.filterTouchesWhenObscured = true`; add `HIDE_OVERLAY_WINDOWS` (normal permission, API 31+) to the manifest. Covers the single-activity Flutter surface incl. backup-passphrase and delete screens. |
| N4 | MINOR | **CI: tag pins, M7 still open, zero secret/SBOM/manifest gates** (Pack 9, row 20). All 6 `uses:` tag-pinned (`checkout@v4`, `setup-java@v4`, `flutter-action@v2`, `upload-artifact@v4`); both workflows still have `pull_request: branches: [main]` (M7 — patch at `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch`, 636 bytes, still unapplied); `dart.yml` has no `paths:`/`concurrency:`; zero gitleaks/semgrep/Trivy/SBOM/manifest-gate/`apksigner`/readelf steps. (`android-native.yml` already has `paths:` + `concurrency:` + an "unsigned release fails closed" step.) Workflow changes are token-blocked from this VM — draft-from-here, Glenn applies. |
| N5 | MINOR | **16 KB: no readelf gate; FFmpegKit AAR alignment unverified** (Play Billing Pack 7/9). No readelf gate in CI. `ffmpeg_kit_extended_flutter 0.6.2` (SHA-pinned in `pubspec.lock:187-195`) ships prebuilt AARs whose `.so` alignment cannot be checked here (no toolchain, no AAB artifact). Play blocks API 35+ updates from **1 Feb 2027** (C5 verified — but Google has moved this date before; re-check Play Console before release). Floors are fine: AGP 9.1.1, KGP 2.4.20, compileSdk 36. |
| N6 | MINOR | **OSS Pack 9 license/SBOM gate is greenfield; hard-block tier needs the GPL carve-out** (OSS C2/C3/C5, D4). Zero SPDX headers (governance is manual via `LICENSES.md` — stands); zero license/SBOM CI gates. The book's Pack 9 template as printed is a fragment with mutable pins (`@v0`/`@master`) and the C3 `scanners:"license"` + `severity:"HIGH,CRITICAL"` combination is suspect (license findings carry no severity — verify against Trivy docs before copying). The hard-block tier (GPL-* fails PR) is incompatible as printed: Tagger **is GPLv3 by design** (root `LICENSE` = full GPL-3.0; `LICENSES.md` documents `ffmpeg_kit_extended_flutter` `type:"full", gpl:true`, plus jaudiotagger LGPL-2.1-or-later). **Plan the carve-out, do not file "Tagger uses GPL" as a finding:** GPL→"Review Required" tier, `.license-waivers.json` (by PURL) for the LGPL component, SHA re-pins per Glenn's decision. |

### Checked, not findings (security lens)

- `requestLegacyExternalStorage="true"` (`AndroidManifest.xml:30`): governs scoped-storage opt-out **only when targetSdk ≤ 29**; the platform ignores it entirely at targetSdk ≥ 30. Repo `targetSdk` is Flutter-managed (`build.gradle:91`, compileSdk 36) — inert dead config. Recommend one-line removal in the next manifest PR (folded into PR-SEC4-A).
- Exported components all legitimate (AudioService/MediaButtonReceiver/widget provider with intent-filters; launcher MainActivity); `taskAffinity=""` + `singleTop`; PendingIntents `FLAG_IMMUTABLE` (`SovereignWidgetProvider.kt:63`); share receiver is user-initiated with no nested-intent forwarding (`MainActivity.kt:104-115`); `sharePhoto` passes `content://` MediaStore URIs (`StorageBridge.kt:287`) + `FLAG_GRANT_READ_URI_PERMISSION` — no FileProvider needed, no `file://` exposure; clipboard writes only non-sensitive ffprobe JSON (`media_inspector_screen.dart:201`); no OkHttp (Dart `HttpClient` only, no `Level.BODY` possible); `StorageBridge` `Log.*` sites log URIs/messages, no secret values; no `FileProvider` gap.
- Wave-2 diff (`5ae526a..de0942a`) adds no new `http://`, secrets, or network clients; manifest diff is only the two S2 attributes; #125 backup assembler encrypts via SOV2 before export (`settings_screen.dart:650`, `_encrypt` → `StorageClient.encryptConfig`).

### Play Billing lens — standing items (no billing surface in Tagger)

No billing dependency exists. `versionCode` default `"1"` (`build.gradle:22`, C10) — standing. Release signing falls back when `SOVEREIGN_KEYSTORE` is unset (`build.gradle:130-151`, `signingConfig` null → debug keystore per AGENTS.md) — standing, Glenn's signing decision (D2). `allowBackup="false"` (`AndroidManifest.xml:31`) makes Pack 8 exclusion advice moot. RTDN/Integrity server halves have no backend (C13) — **Glenn's decision, not filed as buildable**.

---

## §3 — Track 3: Media lens — 1 new MAJOR (T3-MAJ1), 9 new MINOR (T3-M1–M9)

Full track text: `~/workspace/tagger-prs/audit4/track-reports/track3-media.md`.

### (a) Audit-3 FFmpeg findings — verification on de0942a

| ID | Verdict | Evidence |
|---|---|---|
| F1 (+faststart, #121) | **PARTIAL HOLD — gap found (→ T3-M1)** | Holds on every re-encode path: `lib/workbench/video_dsp_builders.dart:26` (`-c:v libx264 … -movflags +faststart` for `mp4` — coordinator re-verified by read); forensics remux/trim `lib/core/media_forensics.dart:935,1040` (`fastStartFlag` for `m4a`); grabber remux `lib/tabs/tab_grabber.dart:628,633`. **Missing** on all stream-copy / extract MP4-family outputs (see T3-M1). The `mkv` default branch (`video_dsp_builders.dart:28`, no flag — coordinator re-verified) is correct — faststart is MP4/MOV-only. Tests exist: `test/workbench_dsp_test.dart`. |
| FF2 mixtape probe (#129) | **HOLDS** | `lib/core/media_probe.dart:128–142` (`AudioFormat`, `probeAudioFormat`, `audioFormatsMatch`); `lib/tabs/tab_pipeline.dart:412–439` probes every track, excludes sample-rate/channel mismatches with per-track log, aborts if <2 match; `test/mixtape_join_test.dart:11,21,31,41`; fixtures `test/fixtures/mixtape-44100-stereo.mp3`, `mixtape-48000-stereo.mp3`. |
| FF3 −nostdin/−hide_banner (#123) | **HOLDS** | `lib/core/ffmpeg_executor.dart:21–24` (`normalizeCommand` prepends `-nostdin -hide_banner`, idempotent — coordinator re-verified by read); `android/app/src/main/python/sovereign_yt/bridge.py:89–96` (`_ffmpegkit_args` prepends for ffmpeg argv only, ffprobe untouched). Zero direct `FFmpegKit.execute` calls in `lib/` outside the executor. |
| FF4 postprocess timeout (#129) | **HOLDS, with precision** | `bridge.py:84` (`_FFMPEGKIT_SESSION_TIMEOUT = 300`); `:214–237` (`_ffmpegkit_exec_full` — `worker.join(timeout)`, raises `TimeoutError`); `:272` (yt-dlp `Popen.run` patch passes the 300 s timeout). Tests: `test/python/test_ffmpegkit_bridge.py:187,211,221–237`. **Precision:** the timeout *abandons the wait, it does not kill the session* — the error string says so verbatim (`bridge.py:230–233`: "in-process session cannot be killed"). Documented behaviour, not a new finding. |
| FF5 forensics rc checks (#126) | **HOLDS** | `lib/core/media_forensics.dart:803,839,851` — all three audit passes check `ReturnCode.isSuccess(...returnCode ?? -1)`; nullable rc handled (`:736`). Test: `test/forensic_audit_return_code_test.dart`. |
| FF6 voice cleanup + dedupe (#130) | **HOLDS** | `lib/core/speech_to_text.dart:130–131` — Whisper filter chain is `highpass=f=80,dynaudnorm,whisper=…`; `:200–227` single `transcribeToSrt` path; `lib/tabs/tab_workbench.dart:948` is the **only** `transcribeToSrt` call site; post-hoc hallucination guard `:182` + `:255–283` (`_silencePhrases` incl. "thank you for watching"). Test: `test/whisper_command_test.dart`. |
| FF7 even crop dims (#121) | **HOLDS** | `lib/workbench/video_dsp_builders.dart:184` (`crop,scale=trunc(iw/2)*2:trunc(ih/2)*2` — coordinator re-verified by read); `:181` scale uses `-2:$h` (even width). |
| FF8 path escaping (#123) | **HOLDS** | `lib/workbench/dsp_builders.dart:25` (`escapeFfmpegPath`); applied at `video_dsp_builders.dart:124,126,170,177,181,184,186,188`, `tab_workbench.dart:1259`; grabber leg `tab_grabber.dart:610–611` (same idiom, landed in #126). |
| FF9 tone rc check (#121) | **HOLDS** | `lib/tabs/tab_workbench.dart:752` (`toneRenderError(returnCode:…, fileExists:…)`); `lib/workbench/dsp_builders.dart:472–476` (fails on `returnCode != 0` **and** on missing output file). Test: `test/workbench_tone_render_test.dart`. |
| FF10 probe helpers / remux decision (#126) | **HOLDS** | `lib/core/media_probe.dart:62–115` (`probeSummary`, `probeVideoCodec`, `probePixelFormat`, `probeSampleRateHz`, `probeStreams`, `probeDurationMs`, `probeAudioCodec`); `:58–59` `isH264Yuv420pAac` gate; grabber uses it for the copy-vs-re-encode remux decision at `tab_grabber.dart:630–633`. Test: `test/media_probe_summary_test.dart`. |

Wave-2 media-path merges re-checked as a group: #121, #123, #126, #129, #130 all hold as above; #131 (`de0942a`, Whisper download widget test via injectable seam — `lib/core/whisper_model.dart:25` `httpClientFactoryForTest`) changes no media behaviour. #127 (mic error forwarding) touches the PCM level bus only, no FFmpeg/media path.

### (b) New findings (lenses only)

#### T3-MAJ1 — MAJOR — B2 with precision: no central ThumbnailRepository; split fallback, unrotated artwork, no cache keys, no tests

Evidence (coordinator re-verified by read): `android/app/src/main/kotlin/com/sovereigntagger/StorageBridge.kt:350–366` `loadPhotoThumbnail` — raw `contentResolver.loadThumbnail(uri, Size(edge, edge), null)` at **:356** (no `CancellationSignal`, bare `catch (_: Exception) {}`), fallback `decodeSampled` + `applyExifRotation` at **:360** (rotation on the fallback only). `loadArtwork` at **:506–540** — raw `loadThumbnail` at **:512**, fallback `MediaMetadataRetriever().embeddedPicture` at **:516–527** with **no rotation on either path**. `applyExifRotation` def **:480**; full-photo path `:372` applies rotation. So Pack 4's three-tier shape (OS thumb → MMR fallback → rotation) is split in half across two functions: photo path has rotation but no MMR; artwork path has MMR but no rotation. Dart side: `lib/core/storage_client.dart:142,166` — both default `size = 256`, not the book's 512; callers pass 64 (`lib/core/sentinel_scanner.dart:446`), 256 (`lib/screens/photos_screen.dart:120`, `lib/tabs/tab_library.dart:98`), 1024 (`lib/screens/main_shell.dart:1047`) with no `(uri, dateModified, size)` cache keying anywhere. Zero `loadThumbnail` tests in `test/`. Zero `CancellationSignal` hits in the repo.

Fix shape: Multimedia Pack 10 Prompt 1 verbatim — one `ThumbnailRepository` with `Size(512,512)` bounds, `runCatching`, MMR fallback **plus rotation on the MMR leg**, `(uri, dateModified, size)` cache keys, `CancellationSignal` plumbed from the grid; route both sites through it; add a lint/test rule failing direct `loadThumbnail(` outside it. In-house reference: Vision's `ThumbStore` + `PhotoThumbs` (not re-verified here — cited from the notes).

Severity rationale: Major, not Blocker — the bare catches mean no crash, but artwork thumbs can display unrotated (visible correctness bug) and cached art goes stale after tag edits.

#### Minors T3-M1–M9

| ID | Finding |
|---|---|
| T3-M1 | **F1 gap: +faststart missing on stream-copy MP4/M4A outputs** (`lib/workbench/video_dsp_builders.dart`). `:124,126` `buildClipVideoArgs` (`-c copy`, no flag); `:186` Mute Video (`-c:v copy`); `:188` Extract Audio to M4A (`-vn -c:a aac -b:a 256k`); `:197` Mux Video + Audio (`-c:v copy`). Out-paths are MP4-family (`lib/tabs/tab_workbench.dart:1116–1123` — video ops keep source ext; M4A extract forces `.m4a`), so a clipped/muted/muxed mp4 or an extracted .m4a keeps `moov` at the end. Coordinator re-verified all four sites by read. Fix: append `-movflags +faststart` on the MP4/M4A copy branches (the book itself shows `ffmpeg -i input.mkv -c copy -movflags +faststart output.mp4`); mkv/webm outputs stay flag-free. The fix is a second remux pass only if a single-pass flag proves unsafe with `-c copy` on device — verify by probing `faststart_moov_before_mdat` (`media_forensics.dart:444` already reports it). |
| T3-M2 | **No cover-art cap: Id3Tagger writes artwork bytes as-is** — `android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt:97–125` `writeArtwork` (mime sniff + size read, no downscale, no byte cap); Dart `_setCover` (`lib/tabs/tab_forge.dart:333–341`) stores the picked bytes unchanged. Pack 8 requires ≤1000×1000 px, sRGB JPEG Q=85, <300 KB. Fix: normalize in `writeArtwork` (or in Forge before `TagIO.write`) and assert the cap in a test with an oversized fixture. |
| T3-M3 | **Whisper download: no Range resume, no disk-space check** — `lib/core/whisper_model.dart:62–107` `_ensureOnce`: single GET, `statusCode != 200` throws, no `Range` header; `.part` is **deleted** on cancel/failure (`:105–111`), so resume is impossible by design; zero `StatFs`/`availableBytes`/free-space hits in `whisper_model.dart` or `settings_screen.dart:1272` (`_downloadWhisper` just calls `ensure`). Coordinator re-verified by read. What *is* built: SHA-256 + atomic rename (`:37` `isReady`, `:59` `ModelDigest.matches`, `:95` `installVerifiedPart`, `lib/core/model_digest.dart:48–61` staging `rename`). Model stays FP32 `base.en`, 147,964,211 B, SHA `a03779c8…` (`whisper_model.dart:14–18`). Fix: resume from existing `.part` length via `Range: bytes=N-`, keep `.part` across failures, pre-flight free-space check (2x vs 1.5x is Glenn's call D5). |
| T3-M4 | **No wall-clock timeout on Dart-side FFmpeg jobs; a hung session wedges the serialized queue** — `lib/core/ffmpeg_executor.dart:54–123` `_drain` awaits `session.executeAsync` with no timeout; `durationMs` is progress-only (`:34,107–112`), not a kill (coordinator re-verified by read). The single-flight queue is the correct Pack 7 shape, but it is head-of-line blocking: one hung native job stalls every later job (including Whisper). The 300 s timeout exists only in the Python bridge (FF4). Fix: watchdog timer per job that calls `session.cancel()` + completes the future with `TimeoutException` after N s (model on `bridge.py:214–237`, including its honest abandon-not-kill note if the native session ignores cancel). Also filed as T6-m3 from the MCP lens — same gap, one fix (PR-T3D). |
| T3-M5 | **Pack 9 CI tests don't exist: no <500 ms abort-latency test, no PCM MD5 invariance test** — zero hits for `500`/abort-latency/MD5-invariance in `test/` (only `media_forensics.dart:1150` mentions MD5 as a corruption *pattern*, not a test). Existing cancellation tests cover pre-launch only (`test/ffmpeg_prelaunch_cancellation_test.dart:28`, `test/workbench_queue_test.dart:615,862,869,889`). Fix: (1) Dart test asserting in-flight `FFmpegExecutor.cancelCurrent` resolves the job future within 500 ms using the existing seams; (2) PCM-MD5 test — decode a golden fixture to raw PCM before/after `TagIO.write`, assert identical hashes — needs a JVM/instrumentation harness for the Kotlin writer, so the harness choice is part of the plan (see PR-T3C). |
| T3-M6 | **Voice capture uses `MIC`, not `VOICE_RECOGNITION`** — `android/app/src/main/kotlin/com/sovereigntagger/PcmRecorderBridge.kt:56` (`AudioRecord(MediaRecorder.AudioSource.MIC, …)`); sample rate is already correct (16 kHz mono: `PcmRecorderBridge.kt:29,41`, `lib/core/voice_input.dart:37,135`), so this is a one-word source change, device-verifiable only. Pack 6: `VOICE_RECOGNITION` bypasses OEM AGC/noise-suppression that distorts speech features. Note the 48 kHz workbench recording is a separate path (lossless toggle) and is unaffected. |
| T3-M7 | **No VAD/Silero gating before Whisper; hallucination defence is post-hoc only** — zero `Silero`/`VAD` hits in `lib/`, `android/`, `test/`. What exists is after-the-fact filtering: `lib/core/speech_to_text.dart:255–283` (`_silencePhrases`, `isLikelyHallucination`) and `srtToPlainText` stripping. Pack 6 wants dead air gated *before* the model runs so it never hallucinates on silence. Fix: energy-gate the 16 kHz PCM (or Silero VAD per the book) in the voice path before `transcribeToSrt`; keep the phrase filter as the second layer. |
| T3-M8 | **No batch resume persistence for large tag batches** — `lib/tabs/tab_pipeline.dart:25–47`: the queue is an in-memory `List<BatchItem>` in widget state; zero SQLite/SharedPreferences persistence in the Pipeline tab. A cancel or phone call mid-batch loses per-track progress; Pack 8 requires persisted per-track `PENDING`/`DONE`/`FAILED` status. Fix: persist batch status (existing store or a small table) and resume unfinished tracks on reopen. |
| T3-M9 | **No LRC export of Whisper segments; timestamps are thrown away** — `lib/core/speech_to_text.dart:193–197`: `transcribe()` deletes the `.srt` in `finally` after `srtToPlainText` strips all timing. Pack 8's `.lrc`/`[mm:ss.xx]` export has no producer (the existing LRC surface is *import* only: `lib/core/dart_spider.dart:522–589` lrclib fetch). Fix: keep the `.srt` sidecar (or convert segments to `.lrc`) alongside transcription instead of deleting it. |

### Open questions (recorded, NOT findings — unverifiable from the repo)

- **OQ1 — Fresh-tag ID3v2 version (v2.3 vs v2.4).** `Id3Tagger.kt:30–33` `init` sets only `TagOptionSingleton.isAndroid = true`; there is **no** `setID3V2Version` call anywhere, and `setReplayGainTag` (`:178–214`) branches on `is ID3v23Tag` vs else — i.e. the version follows the *existing* tag. For a tagless MP3 the version is jaudiotagger 3.0.1's internal default (`android/app/build.gradle:314`), which cannot be determined from this repo. Pack 1's v2.3-default + TYER/TDRC acceptance criteria therefore cannot be asserted or denied here. **Device check:** write tags to a tagless MP3 on device, read back the version byte + TYER vs TDRC.
- **OQ2 — GEOB/PRIV (DJ-frame) preservation.** Zero `GEOB`/`PRIV`/unknown-frame hits in `lib/`, `android/`, `test/`. Whether jaudiotagger 3.0.1 preserves Serato/Rekordbox frames across `audioFile.commit()` is a library behaviour, not visible in this code. **Device check:** tag-write round-trip on a fixture MP3 carrying GEOB/PRIV, then read the frames back.
- **OQ3 — Q5_1 (~60 MB) vs the FFmpegKit `whisper` filter.** Unverified whether the filter loads Q5_1; model stays FP32 `base.en` (`whisper_model.dart:14–18`). Device-side verification only (D7).
- **OQ4 — Does the FFmpegKit `whisper` filter resample non-16 kHz input?** `buildWhisperCommand` (`speech_to_text.dart:135–147`) passes the input straight to the filter with no `aresample`; the voice path records at 16 kHz natively, but Workbench transcription of an arbitrary-rate file has no 16 kHz prep step. **Device check** (or filter-docs check) before adding a resample stage.
- **OQ5 — 16 KB ELF alignment of bundled `.so` files.** `android/app/build.gradle:77` sets only `ndkVersion = flutter.ndkVersion`; no `-Wl,-z,max-page-size=16384` flag anywhere. Needs APK inspection / a CI check; belongs with the Gradle/CI track, not filed here (see N5).

### Holds / non-findings (media lens, with evidence — do not re-file)

- **FFmpeg GPL: not an indictment.** `pubspec.yaml:17` (`ffmpeg_kit_extended_flutter: ^0.6.2`), `:69–71` (`type: "full"`, `gpl: true`); repo is public GPLv3. Pack 5's LGPL rule is consistent with the Tagger and bites only other repos (D6 standing rule).
- **n_threads: nothing live.** No `whisper.cpp`, no `n_threads`, no `abort_callback` in the repo — the audio book's `n_threads=4` error has no Tagger surface; the Multimedia book's `n_threads=2` is already correct and needs no action here. (`detectPerformanceCoreCount()` is pseudo-code per book error E4 — never pasted.)
- **Loudnorm dBTP split: NOT live in code.** Code pins **−1.5 dBTP everywhere**: `lib/workbench/dsp_builders.dart:87,91,98,109,111` (`TP=-1.5`, defaults `I=-14, LRA=11`), measured defaults `:105`. The book's −1 vs −1.5 split is a book-internal inconsistency only. **Loudnorm ≠ Flat Curve** — two-pass loudnorm is an explicit Workbench DSP op (`lib/tabs/tab_workbench.dart:1230–1238`); it must never be presented as the M2 fix.
- **ReplayGain (Pack 8, tag-don't-normalize): already built.** Workbench SCAN REPLAYGAIN writes the tags (`tab_workbench.dart:243–244` → `TagIO.write` → `Id3Tagger.kt:178–214` TXXX); the player reads them (`lib/core/playback_fx.dart:204–208`). This also settles D10's direction for the player path.
- **Pack 8 six-step protocol: mostly present at the Forge level.** Working copy (step 1), in-place native write on the copy (step 3), read-back verify (step 4: `lib/tabs/tab_forge.dart:880,888,946` — write → verify → final verify), grant flow (step 5: `tab_forge.dart:908` `requestWriteAccess` → `MainActivity.kt:699–730`), `scanFile` helper exists (`StorageBridge.kt:1024–1025`; call-site coverage not fully traced — not claimed as a gap). Missing: cover cap (T3-M2) and batch resume (T3-M8).
- **AC/DC `/` wrinkle: already handled.** Sentinel never splits artists on `/` (`lib/core/sentinel_policy.dart:63–64` `_featMarker`/`_featSeparator` match only `feat/ft/featuring` and `, & and/x/with`; `:128–142` `splitFeaturedArtists`); `ac/dc` is a formal name (`lib/core/sentinel_names.dart:9`); test asserts `titleCase('ac/dc') == 'AC/DC'` (`test/sentinel_policy_test.dart:74,77`). D9's fixture ask is satisfied — propose **close**.
- **CV v1.1: nothing new for Tagger.** C8 (MobileCLIP license gate) is FIXED in the book (notes lines 44–60) — not re-filed. C1/C15/C16/C18/C19/C20 are book-template values with no Tagger code surface: zero OCR/ML Kit/`textRecognition` hits in `lib/`/`android/`; zero `dhash`/`pHash` hits. Pack 5 dHash is a **product decision** for the photos grid (burst dedup), not a finding.
- **Local AI Packs 4/5/8/9:** Pack 4 KV caching — N/A (no LLM in Tagger). Pack 5 JNI abort/Mutex — N/A as JNI (no whisper.cpp); the Dart equivalent exists (serialized `FFmpegExecutor` queue + `cancelCurrent`). Pack 9 llama-bench — N/A (no llama.cpp); no benchmark/RTF harness exists, which is covered by T3-M5 instead. Pack 8 — see T3-M3 (Range + disk check missing; SHA-256 + atomic rename built).
- **Whisper engine shape confirmed:** filter line `lib/core/speech_to_text.dart:131` (was :162 in the audio book — stale); `_downloadWhisper` `lib/screens/settings_screen.dart:1272` (was :1335 — stale); no `mediaProcessing` FGS (only `mediaPlayback`, `AndroidManifest.xml:22–23,73`) — N10 is migration-spec only while on the FFmpegKit filter.
- **Grabber cookies/bot-wall: not downgraded.** PR #14 + #95 remain more specific than the books' generic advice; no finding.
- **NVENC inert; AV1 unverified** — zero hits for either in `lib/`/`android/`; never promise AV1 output.

### Notes correction (verified live on de0942a — the multimedia notes are wrong in one place)

- **C-M2 is WRONG as written and must be corrected in the notes.** The notes claim "`createWriteRequest()` — zero hits anywhere" and "IS_PENDING present only in `exportPhotoToPictures`". Both are false on de0942a: `MediaStore.createWriteRequest` exists at `android/app/src/main/kotlin/com/sovereigntagger/MainActivity.kt:716`, inside `requestWriteAccess` (`:699–730`) — API 30+ gated, `startIntentSenderForResult` with `REQ_WRITE` (`:48`), pre-R fallback via the recoverable queue (`:752–779`, `REQ_RECOVERABLE_WRITE`), result handled at `:785` (coordinator re-verified `:699–730` by read). Dart wrapper `lib/core/storage_client.dart:78`, callers `lib/tabs/tab_forge.dart:908` and `lib/tabs/tab_pipeline.dart:224`; `StorageBridge.kt:596` `urisNeedingWriteGrant` already computes the per-batch needed set. **IS_PENDING is at 8 sites across 4 functions:** `:159,224` (`addToMediaStore` `:144`), `:388,400` (`exportPhotoToPictures` `:378`), `:439,450` (`exportPhotoFileToPictures` `:428`), `:1036,1041` (`exportTextToDownloads` `:1028`), `:1231,1248` (`exportConfig` `:1224`). **D3 is therefore reframed: EXTEND the existing grant flow to batch tag edits (Multimedia Pack 8 step 5), not build from zero.**
- Notes' C-M3 line numbers re-verified exact on de0942a: `:356`, `:512`, `:480`, `:360`, `:516` — all as cited. Notes' C-M8 line numbers re-verified exact: filter `:131`, `_downloadWhisper` `:1272`.

---

## §4 — Track 4: UI/Perf lens — 3 new MAJOR (T4-M1–M3), 9 new MINOR

### New Majors

| ID | Finding |
|---|---|
| T4-M1 | **Zero frame telemetry anywhere.** No `FrameTiming`, no frame-time collection, no jank reporting on any surface — the app cannot tell whether it drops frames, so every perf claim about the UI is unmeasured. Fix shape: collect `FrameTiming` (via `SchedulerBinding.addTimingsCallback` or the existing frame hooks) on the heavy surfaces (Photos grid, Workbench wave view, Library) and surface it in Doctor; acceptance is a measured baseline, not a number. |
| T4-M2 | **No golden tests.** Zero golden (screenshot-comparison) tests in `test/` — visual regressions in the CyberBackdrop/shader surfaces, the wave painter, and the tab chrome have no automated guard. Fix shape: add golden tests for the key widgets (workbench wave view, Photos grid tile, Library row, Doctor screen) with checked-in goldens. |
| T4-M3 | **Wave painter without RepaintBoundary** — `lib/tabs/tab_workbench.dart:1880`: the `_PcmWavePainter` `CustomPaint` sits in an `Expanded` inside a `Column` with no `RepaintBoundary` ancestor in the immediate vicinity (coordinator re-verified `:1872–1892` by read — `CustomPaint(size:…, painter: _PcmWavePainter(_waveBars))` at `:1880`, no boundary wrapper). Every amp-meter tick repaints the whole subtree instead of just the wave. Fix: wrap the `CustomPaint` in a `RepaintBoundary` (and confirm the backdrop/shader surfaces already have their own — `CyberBackdrop` does, per AGENTS.md). |

### New minors (9)

- **No 16 KB ELF gate in CI** — no readelf gate on any workflow; the bundled `.so` alignment is unchecked (same gap as N5/OQ5 — one gate fixes both; workflow change, Glenn applies).
- **JSON-path costs quantified** — whole-file rewrite per mutation, 8 call sites, O(n) `byUri`, O(n·256) vector query. The JSON stores (Sentinel/Ghost memory) rewrite the whole file on every mutation; the vector query is O(n·256). Not a correctness bug — a scaling note with measured shapes; fix shape is the standing PR-N Drift-vs-JSON decision (Glenn's call), not a silent rewrite.
- **Analyze runs `--no-fatal-infos`** — info-level lints (e.g. the `#131` `deprecated_member_use` footnote at `whisper_download_test.dart:11`) cannot fail CI. Note: Track 5 could NOT independently confirm that footnote — line 11 is the crypto import. Keep `--no-fatal-infos` or drop it is a CI decision; record it.
- **No benchmark harness** — no frame-time, startup-time, or op-latency benchmark exists anywhere (pairs with T4-M1 and T3-M5's missing abort-latency test).
- **onTrimMemory covers EmbeddingGemma only** — the trim handler releases the embedding model but no other cache (thumbnails, vectors, audio buffers).
- **16 bare `pumpAndSettle()`** in widget tests with no timeout — a never-settling animation hangs the test run instead of failing fast.
- **15 sequential EQ prefs writes** — the 15-band EQ save writes each band as a separate SharedPreferences write instead of one batch/transaction.
- **Raw Thread per platform call** — platform-bridge code spawns a raw `Thread` per call instead of a shared executor/pool.
- **Animated blur on Mali-G57** — an animated blur effect runs on the workbench/library surface; the Mali-G57 (Moto G 2025) is a weak GPU for per-frame blur — device-verifiable perf risk, no measurement exists (pairs with T4-M1).

### Holds (UI/perf lens)

H1 sealed DoctorState CLOSED, H2/H3 CLOSED, H4/H8 CLOSED, H6 CLOSED, H7 partial, H5 Pigeon unchanged (13 untyped MethodChannels — still 13, no codegen run).

---

## §5 — Track 5: Data/CI/QA lens — 0 new MAJOR, 1 new MINOR (T5-Q8R)

- **C1–C4 still open (Majors, workflow-gated)** — M7 (C1), `dart.yml` concurrency (C2), `paths:` filters (C3), SHA-vs-tag (C4, Glenn's decision). All draft-from-here / Glenn-applies; the M7 patch still sits unpushed at `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch`.
- **Q1/Q3/Q4/Q5/Q7/Q9 CLOSED** by #119/#120/#125/#127/#128/#131 (D6 backup assembler tested, M1 wiring tested, Whisper download widget test, mic wiring, golden fixtures, debounce `flushNow`).
- **Q2/Q10 still open (blocked builds)** — W2-11 (Q2, operative M2 guard test) and W2-16 (Q10, `find.byKey`) were NOT built; awaiting Glenn's go-ahead on the execution-risk flag. Do not build without it.
- **D9's O(n·m) upsert shape is gone** — map-indexed `upsertAll` landed.
- **Dart inventory:** 51 test files, ~431 `test(` + 57 `testWidgets(`.
- **T5-Q8R (new Minor):** huge `limit` passes unclamped into `ytsearch{limit}:` — `bridge.py:405-416` (coordinator re-verified by read). The clamp was explicitly deferred by the #128 builder and documented in the test file. Fix: clamp `limit` to 1–50 in `search_media` (builder decides, documents — per the W2-14 note).

---

## §6 — Track 6: MCP/Ghost lens — 3 new MAJOR (T6-M1–M3), 3 new MINOR (T6-m1–m3)

### New Majors

| ID | Finding |
|---|---|
| T6-M1 | **No golden tool-selection eval for the 12-intent Ghost surface.** GhostBrain/Ghost tool selection has no golden set: no recorded prompt→tool→args fixtures, no accuracy metric. A prompt, routing, or schema change can silently re-route intents and nothing measures it. Fix shape: check in a golden eval set (one fixture per intent, 12 intents) asserting the selected tool + arguments; run it in CI. This is the Ghost-side analogue of T4-M2's missing goldens. |
| T6-M2 | **Model downloads have no read timeout — only `connectionTimeout` 20s/30s.** `whisper_model.dart` sets `connectionTimeout = 20s` (coordinator re-verified by read, `:62`); pCloud `_call` sets 30s. A stalled transfer after connect hangs forever — no read/idle timeout on any model download (Whisper, Whistle, EmbeddingGemma). Fix: add a read/idle timeout (or stall watchdog) to the model-download paths; folds into PR-T3C with T3-M3's Range resume (same files, same download paths). |
| T6-M3 | **Whisper transcribe has no async `job_id` shape.** Transcription is a synchronous in-flight call with no job handle: no `job_id`, no progress/cancel-by-id, no resume. This is the B1 shape from the MCP Tool Bridges lens (Pack 4: Whisper transcribe as async `job_id`). Fix: give `transcribeToSrt`/the workbench Whisper path a job handle (`job_id`, status query, cancel-by-id) modeled on the yt-dlp `active_jobs` shape. B1's remaining limbs after PR #110 (Settings download + on-demand fetch landed): unbundled 141 MB model + no `job_id` shape. |

### New minors

| ID | Finding |
|---|---|
| T6-m1 | **IS_PENDING orphans on export failure (wording corrected by coordinator).** The export functions DO have outer try/catch — but a null output stream still publishes an empty file, a write throw leaves an orphaned `IS_PENDING=1` row (no deletion in catch), `update()` is unchecked (`exportTextToDownloads`:1028, `exportConfig`:1224); legacy branches write directly, no `.tmp`/rename. Fix: delete the MediaStore row on write failure, check `update()` results, route legacy branches through `.tmp`+rename. Folds into PR-T3B's tag-write hardening or its own small PR — builder decides, records the call. |
| T6-m2 | **Ghost errors are prose, no valid-ID echo.** Ghost tool errors return human prose with no machine-usable echo (no valid-ID / error-code shape), so callers cannot distinguish "unknown intent" from "bad argument" from "backend down". Fix: give Ghost errors a stable code + echo of the offending ID/argument (pairs with T6-M1's eval set — the eval asserts the error shape too). |
| T6-m3 | **No wall-clock timeout on FFmpeg jobs.** Same underlying gap as T3-M4 (Dart-side `_drain` awaits `session.executeAsync` with no timeout) — one fix, filed from both lenses. Fold into PR-T3D; do not build twice. |

### Holds (MCP/Ghost lens)

No billing surface; no document-export surface; retry budget is Glenn's 2 everywhere (the MCP Bridges book's 3–5 contradicts it — Glenn wins, do not plan a third retry anywhere); WhisperModel Pack 8 delivery holds (SHA-256 + atomic rename); B1 narrowed (PR #110 landed Settings download + on-demand fetch; remaining limbs: unbundled 141 MB model, no `job_id` shape — T6-M3).

### Coordinator corrections to Track 6 (verified by me on origin/main de0942a — these override the track's wording)

1. **Track 6's "M1 STILL OPEN, zero assignments" is WRONG.** The assignment exists at `lib/screens/main_shell.dart:1162` (`SentinelStore.isHeavyOperationActive = heavyOperationActive` — coordinator re-verified by read in this synthesis pass); extracted fn at `:73`, read at `ghost_world.dart:715`. Tracks 1, 4, 5 all confirm **M1 HOLDS**. Do not re-file it.
2. **Track 6's "B2 fixed by PR #103" is imprecise.** Raw `loadThumbnail` sites remain at `StorageBridge.kt:356` (photo) and `:512` (artwork); no `ThumbnailRepository` exists. The precise finding is T3-MAJ1, not "B2 fixed".
3. **T6-m1 wording corrected** (see the minor above): export functions DO have outer try/catch; the gap is the orphaned `IS_PENDING=1` row + unchecked `update()` + no `.tmp`/rename on legacy branches.

---

## §7 — Coordinator verification log (synthesis pass, plain file viewing only)

After the execution-risk flag trip (§11), the coordinator verified the following by `muse.read` on the read-main tree (detached HEAD `de0942a`) — no exec, no git, no test runs inside repo content after the trip:

- **CONFIRMED:** F1 re-encode hold (`video_dsp_builders.dart:26` mp4 `+faststart`, `:28` mkv branch clean); FF7 even-crop (`:184`); T3-M1 all four copy branches (`:124,126` clip, `:186` mute, `:188` M4A, `:197` mux — no flag); T3-M3 (`whisper_model.dart:62–107`, no Range, `.part` deleted `:105–111`, no free-space check; `connectionTimeout = 20s` only); T3-M4 (`ffmpeg_executor.dart:54–123`, `await session.executeAsync` with no timeout, `durationMs` progress-only); M1 assignment (`main_shell.dart:1162`); S12 (`tagger_web_screen.dart` — `initState` `:44`, no `dispose()`, `:74–97` record-only handlers); N1 (`cloud_pcloud.dart:24` `_tokenFlow = 'token'`, `:45–52` authorize URL, `:57–76` fragment parse); S13 residual (`.opencode/agents/sovereign-library-widget.md:87,107` — XOR `0x53` as if live); S14 residual (`secret_store.dart:52–54` swallow into `debugPrint`; `main.dart:32–35` success-only report); S3 hold (`embedding_model.dart:334–348` Bearer only via `bearerTokenForHost`); T5-Q8R (`bridge.py:405–416` raw `limit` interpolation); T4-M3 (`tab_workbench.dart:1880` `_PcmWavePainter` `CustomPaint`, no `RepaintBoundary` in the immediate vicinity); T3-MAJ1 (`StorageBridge.kt:356` photo / `:512` artwork raw `loadThumbnail`, fallback rotation split as described); C-M2 correction (`MainActivity.kt:699–730` `requestWriteAccess`, `createWriteRequest` at `:716`, API 30+ gated, pre-R recoverable fallback).
- **ACCEPTED on track evidence (not re-read in synthesis):** T4-M1/M2 and the 9 T4 minors; T6-M1/M2 (read-timeout half)/M3 and T6-m2; T5's C1–C4/Q-closures; T2's S2/S4/S5/S7/S8/S10/S11 holds and N2–N6; T3's T3-M2/M5–M9 and the holds list. Each carries file:line evidence from its track report; the Dart suite, `flutter analyze`, and device behavior behind them remain unverifiable from this VM.
- **NOT re-run in synthesis:** the Python suite (flag trip — see §11). Standing count: **116 tests, OK** (Track 1, verified 3× on 5 Dec 2026).

---

## §8 — Consolidated implementation-PR plan queue

Draft PR bodies: `~/workspace/tagger-prs/audit4/pr-bodies/` (one file per batch below). Buildable batches target main `de0942a` as drafts; coordinator verification hunk-by-hunk, Python suite re-run, `diff --check`, read-PR-diff-back + empty-blob check — the same rules as waves 1–2. **No merges, no PRs opened, no builds by this audit.** Sequencing: do not parallelize batches that touch the same files.

| # | Batch | Findings | Principal files | Notes |
|---|---|---|---|---|
| 1 | PR-T3A | T3-MAJ1 + D1/D2 | new `ThumbnailRepository.kt`; `StorageBridge.kt` (`:350–366`, `:506–540`); `ExifOrientation.kt`; `build.gradle` (add `androidx.exifinterface:exifinterface:1.4.2`); `lib/core/storage_client.dart:142,166` (default 256 → 512) | **First — the Major.** Acceptance: zero direct `loadThumbnail(` outside the repository (grep-enforced); artwork rotates like photo thumbs on a 90°-EXIF fixture; cache invalidates after tag edit (`dateModified`+`size` key); grid scroll cancels in-flight decodes (`CancellationSignal`). Verify: `flutter analyze`, Dart suite + new thumb tests; device: Moto G Photos grid on EXIF-rotated set. |
| 2 | PR-T3D | T3-M1, T3-M4, T6-m3 | `lib/workbench/video_dsp_builders.dart:124,126,186,188,197`; `lib/core/ffmpeg_executor.dart:54–123` | Small, mechanical; second. Acceptance: every MP4/M4A output emits `moov` before `mdat` (assert via `faststart_moov_before_mdat`, `media_forensics.dart:444`); hung job (stubbed session) is cancelled by the watchdog and the queue drains. Tests: `test/workbench_dsp_test.dart`, `test/workbench_queue_test.dart`. |
| 3 | PR-T3B | T3-M2, T3-M9, D3, T6-m1 | `Id3Tagger.kt:97–125`; `lib/tabs/tab_forge.dart:333–341,880,888,908,946`; `lib/core/speech_to_text.dart:193–197`; `lib/tabs/tab_pipeline.dart`; `lib/core/storage_client.dart:78`; `StorageBridge.kt:596,1028,1224` | Sequence after PR-T3A (same `StorageBridge.kt`). Acceptance: 4000 px / 2 MB cover stored ≤1000 px / <300 KB (test-asserted); batch tag edit shows **one** OS consent dialog for the whole batch (API 30+, pre-R path intact); Whisper transcription leaves a `.lrc`/`.srt` sidecar; export write failure deletes the `IS_PENDING=1` row (T6-m1). |
| 4 | PR-T3C | T3-M3, T3-M5, T3-M6, T3-M7, T6-M2, D5/D7 | `lib/core/whisper_model.dart:62–107`; `PcmRecorderBridge.kt:56`; voice path (`lib/core/voice_input.dart` / `speech_to_text.dart`); new tests | Needs D5 (2x vs 1.5x) + the PCM-MD5 harness decision (JVM vs instrumentation). Acceptance: interrupted 141 MB download resumes (`.part` retained, `Range` sent); download refuses below the D5 threshold with a clear error; capture source is `VOICE_RECOGNITION`; silent input never reaches the model; abort-latency test asserts <500 ms; PCM-MD5 test asserts identical hashes; read/idle timeout on model downloads (T6-M2). |
| 5 | PR-SEC4-A | S12, N3, S13 residual + flag removal | `lib/screens/tagger_web_screen.dart`; `MainActivity.kt` (tapjacking pair); `AndroidManifest.xml` (`HIDE_OVERLAY_WINDOWS`, remove `requestLegacyExternalStorage`); `.opencode/agents/sovereign-library-widget.md:87,107` | Acceptance: `flutter test`; device: Genius page → close → reopen shows no persisted session; 302 to off-allowlist host is blocked; overlay app cannot tap through on the backup-passphrase screen. |
| 6 | PR-SEC4-B | S14 residual | `lib/core/secret_store.dart:52–54`; `lib/main.dart:32–35`; `doctor.py:51`; `doctor_state.dart:41,62`; `test/python/test_doctor_registry.py` + a Dart unit test | Acceptance: forced migration failure appears in Doctor on next boot (persistent state, not a log signature); success path unchanged. |
| 7 | PR-T4A | T4-M1, T4-M2 | Frame-timing collection (new, `SchedulerBinding` timings on Photos grid / Workbench wave / Library + Doctor surfacing); golden tests (new goldens for wave view, Photos tile, Library row, Doctor screen) | Acceptance: a measured frame-time baseline exists in Doctor; golden tests fail on a deliberate visual regression. Device: Moto G frame profile on the wave view. |
| 8 | PR-T4B | T4-M3 + animated-blur minor | `lib/tabs/tab_workbench.dart:1880` (`RepaintBoundary` around the `_PcmWavePainter` `CustomPaint`); blur surface | Acceptance: amp-meter tick repaints only the wave region (verify by repaint-rainbow / frame profile on device); blur cost measured on Moto G (Mali-G57) before/after. |
| 9 | PR-T4C | Perf hygiene minors | EQ prefs batching (15 sequential writes → one batch); raw `Thread` → shared executor; `onTrimMemory` widened beyond EmbeddingGemma; `pumpAndSettle()` timeouts (16 sites); benchmark harness (pairs with T3-M5); `analyze --no-fatal-infos` decision | JSON-path costs: **no code until the PR-N Drift-vs-JSON decision (Glenn's call)** — record the measured shapes only. Acceptance: EQ save is one prefs transaction; no bare `pumpAndSettle()` without timeout; benchmark harness runs in CI. |
| 10 | PR-T5A | T5-Q8R | `android/app/src/main/python/sovereign_yt/bridge.py:405–416` | Clamp `limit` to 1–50 in `search_media` (builder decides, documents — per the W2-14 note). Tests: `limit` 0/−1/huge → clean `error` JSON or documented clamping. Verify: Python suite in CI. |
| 11 | PR-T6A | T6-M1, T6-m2 | Ghost tool-selection golden eval set (12 intents, prompt→tool→args fixtures + accuracy assertion); Ghost error shape (stable code + valid-ID echo) | Acceptance: eval runs in CI; a deliberate mis-route fails it; error shape asserted by the eval (bad ID echoes the ID). |
| 12 | PR-T6B | T6-M3 | `lib/core/speech_to_text.dart`; `lib/tabs/tab_workbench.dart:948` Whisper path; job handle (`job_id`, status, cancel-by-id) modeled on yt-dlp `active_jobs` | Sequence after PR-T3B/T3C (same files). Acceptance: transcription returns a `job_id`; status query works; cancel-by-id stops the job; B1's last limb closes except the unbundled-model decision. |
| 13 | PR-SEC4-C | N1 | `lib/core/cloud_pcloud.dart:45–52,57–76`; Custom Tabs + verified App Link (`autoVerify` + `assetlinks.json`); `parseAuthRedirect` code exchange | **Needs Glenn's call first** (PKCE support verification + pCloud console redirect-URI change for the user-owned client ID). Acceptance: sign-in completes end-to-end on device; no token in any URL fragment/history; a second app registering `sovereigntagger://` cannot intercept the return. |
| 14 | PR-SEC4-D | N2 | `StorageBridge.kt:77–89` key gen (`setUserAuthenticationParameters`, `setInvalidatedByBiometricEnrollment`); `BiometricPrompt.CryptoObject` gate on vault unlock | **Plan only — Glenn's call.** Acceptance: vault unreadable without fresh biometric; enrollment invalidation forces re-key; StrongBox-absent device falls back to TEE without crash. |
| 15 | PR-SEC4-E | N4, N5, C1–C3, T4 16 KB gate | `.github/workflows/dart.yml`, `.github/workflows/android-native.yml` | **Glenn applies — token-blocked from this VM.** Apply the M7 patch; re-pin all 6 `uses:` to 40-char SHAs (resolve live); add `paths:`/`concurrency:` to `dart.yml`; add Pack 9 Python manifest guard + gitleaks step; add readelf gate parsing **every** `PT_LOAD` `p_align` on the debug APK's `.so` files (assert `0x4000` or multiple). Acceptance: CI green on a non-main-base PR; gate fails on a deliberately misaligned fixture `.so`. |
| 16 | PR-SEC4-F | N6 | SBOM (anchore/sbom-action, CycloneDX 1.7) + Trivy license scan with the Tagger GPL carve-out (GPL→Review Required) + `.license-waivers.json` for jaudiotagger LGPL-2.1 | **Glenn applies — token-blocked.** **Verify C3 against Trivy docs first** (drop the `severity:` line if license findings carry none). Acceptance: PR introducing a GPL dep passes with a review flag; an AGPL/CC-BY-NC dep fails; SBOM attaches to releases. |

### NOT buildable from this VM (local-model spec / Glenn's browser)

- **W2-11 (Q2) + W2-16 (Q10):** still NOT built — awaiting Glenn's go-ahead on the execution-risk flag. Do not build without it.
- **C4 (SHA-vs-tag):** Glenn's decision first, then Option A (stay on tags, record risk) or Option B (SHAs + Dependabot, SHAs resolved live at apply time).
- **C9 (release practice):** `release.yml`, tags, `SHA256SUMS` — only when Glenn wants a tagged release.
- **S6 Python half:** `spider.py:_get` redirect validation stays in the local-model spec under the execution-risk flag (PR-M block covers `spider.py`/`updater.py`).
- **S9/S15:** standing decisions, not builds.
- **Device checklist** (Glenn-side — see §10), **M7 workflow push**, **Pigeon codegen** (needs a Flutter machine), **pubspec `path` dep removal** (needs Flutter lockfile regen), **full Drift-vault migration design** (alternative to the JSON path) — all go in `~/workspace/tagger-prs/audit2-fixes/LOCAL-MODEL-SPEC.md` (still not written; now also covers this audit's blocked items: workflow edits, FLAG_SECURE scope, SHA-vs-tag decision, release practice decision, PR-M, jaudiotagger ID3-version check OQ1, FFmpegKit stdin behavior, Whisper-filter resampling check OQ4).

---

## §9 — Decisions for Glenn (listed, never decided by the audit)

**From this audit (new):** D1 build the central `ThumbnailRepository`? (T3-MAJ1 — Pack 10 Prompt 1 is the work order.) · D2 migrate legacy ExifInterface → AndroidX 1.4.2? (exactly two files; adds the dep too; fold into PR-T3A.) · D3 extend the existing `createWriteRequest` grant flow to batch tag edits? (reframed per the C-M2 correction.) · D4 Whisper migration FFmpegKit filter → whisper.cpp JNI, or stay? (Packs 6–7 are migration spec.) · D5 disk-space rule: 2x (Multimedia Pack 7) vs 1.5x (Local AI Pack 8)? (141 MB model: 282 MB vs 212 MB.) · D6 standing rule "Tagger = GPL build, all other apps = LGPL build" — record as-is. · D7 Q5_1 swap: device-side verification first (OQ3). · D8 MemoirForge dictation: out of Tagger scope, not decided here. · D9 AC/DC fixture: already satisfied — propose **close**. · D10 Loudnorm: tag ReplayGain (already built for the player path) while two-pass loudnorm remains a separate explicit Workbench DSP op — no conflict. · N1 flow change (PKCE/App Link + pCloud console change). · N2 biometric Class 3 gate on the vault. · C13 RTDN/Integrity backend (no backend exists). · Signing route (D2) · versionCode scheme (D4) · 16 KB date re-check in Play Console (Google has moved it before). · Trivy C3 verification before PR-SEC4-F. · C4 SHA-vs-tag. · C9 release practice. · PR-N Drift vs JSON (the JSON-path costs are measured; the rewrite decision is Glenn's).

**Standing (unchanged from audits #1–#3, do not re-litigate):** B1 shape; M1 assign-vs-delete; PR-L migration window; mutagen keep-or-drop; hands-free D2/D3; slice-5 allowlist approvals (none given); pCloud OAuth app provisioning (Glenn's side); #99 `ERROR: Bad state:` prefix (PR-M's T1n fix would resolve it — blocked); Hunter 7 decisions (14 Nov 2026, unanswered); #92 Q1/Q2/Q3; #93 threshold/cap + cold-index auto-fetch vs RETRY-gating; #94 play-recording confirmation, Forge follow-up trigger, Sentinel-screen offer surface; bot-wall COOKIES INSTALLED question (does his grabber tab say COOKIES INSTALLED or not); #131 `deprecated_member_use` footnote at `whisper_download_test.dart:11` (Track 5 could NOT independently confirm it — line 11 is the crypto import; CI runs analyze `--no-fatal-infos`, so an info-level lint would not fail it); M1 Forge follow-up (Forge `_isProcessing` not a guard term); B2 SDK ≥ Q thumbnail caveat (platform `loadThumbnail` path relies on system orientation correction); PR-L edge (vault unavailable at boot: legacy plaintext stays in prefs but reads empty until re-entered — fail-closed); PR-N-small judgment call (`restoreSnapshotJson()` deliberately bypasses PR-A's `_requireLoaded` gate so restore can repair a failed load); M4 honest limit (orphaned `extract_info` runs to completion in its daemon thread, result discarded); D11 behavior note (one bad-typed hit now fails the whole store load loudly — restore from backup is the recovery).

**W2-11 go-ahead still unanswered** (options widget sent 5 Dec 2026, 00:10 CST: "Yes — go ahead with W2-11 from main 9e47d49" / "Not yet — hold W2-11 for now"). On "yes": build W2-11 (Q2 operative M2 guard test), then W2-16 (Q10 find.byKey), then the audit #4 build wave. On "hold": leave queued; do not re-ask.

---

## §10 — Open questions / device checks (Glenn-side; not code findings)

- **OQ1–OQ5** (see §3): ID3v2 version on fresh tags; GEOB/PRIV preservation; Q5_1 vs FFmpegKit `whisper` filter; filter resampling of non-16 kHz input; 16 KB ELF alignment of bundled `.so` files (APK inspection).
- **B2 rotation:** open Photos grid on an EXIF-rotated set, confirm orientation; rotate a file's EXIF, re-tag, confirm art refreshes (gates PR-T3A).
- **Whisper resume:** kill a 141 MB download mid-way, resume it (gates PR-T3C); transcribe 10 s of silence, confirm no model call / no hallucinated output (T3-M7).
- **Faststart:** clip/mute/mux an mp4, confirm faststart via the forensics inspector (gates PR-T3D).
- **Batch grant:** batch-edit 3 owned tracks, confirm a single OS consent dialog (gates PR-T3B); transcribe, confirm the `.lrc`/`.srt` sidecar exists and timestamps match the audio.
- **WebView:** Genius page → close → reopen shows no persisted session; 302 to off-allowlist host is blocked; overlay app cannot tap through on the backup-passphrase screen (gates PR-SEC4-A).
- **Frame profile:** Moto G frame profile on the wave view + blur surface (gates PR-T4A/T4B).
- **Host gate + Moto G smoke** for PRs #97–#101, wave-1, and wave-2 (#118–#131) merges — still outstanding; #100's Flat Curve guard especially wants a device check.
- **PCM-MD5 harness choice** (JVM vs instrumentation) to be settled in PR-T3C since the writer is Kotlin-native.

---

## §11 — Process notes (for the parent agent)

- **Execution-risk flag trip (coordinator synthesis pass, 5 Dec 2026 ~18:00 UTC).** The coordinator's `exec` running `find ~/workspace/tagger-prs/audit4 ~/workspace/tagger-prs/audit3-fixes -maxdepth 3 -type f` plus `ls` listings tripped a runtime execution-risk check (the immediately preceding `ls` + `git log`/`git status` in `read-main` did NOT trip it). Per the standing flag rule the coordinator stopped all exec/git/test activity inside repo content immediately — no retry, no routing around it — and completed synthesis by plain file viewing (`muse.read`) plus the already-delivered track reports. Consequence: the Python suite was **not** re-run in the synthesis pass; standing evidence is Track 1's **116 tests, OK, verified 3× on 5 Dec 2026**. The notice's prohibitions (no run/clone/checkout/apply/test of the content, no git commands inside it) were observed for the rest of the synthesis. This trip is reported exactly as it happened; it is NOT treated as permission for any flagged work elsewhere, and no track's earlier clean read is affected (Tracks 2 and 3 both reported no flag trip on their own reads from `read-main`).
- **Security track agent: 4 failed exec calls, cause unknown.** Recorded execution results attached to the Track 2 handoff show 4 `exec` calls with `execution_status: unknown`, `tool_status: failed` (events 71845, 71849, 71872, 71882). The track's report is complete; the failures did not block it. No retry was attempted.
- **Transient "subprocess executor is draining" hiccups** hit Tracks 4/5; both recovered on retry. Not the execution-risk flag.
- **Track 3 Python note:** `python3 -m pytest` → `No module named pytest` on this VM, and the `audit3-fixes/venv-ytdlp` venv has no pytest either. Track 3 cited Python tests by file:line from reading them; it did not run them. (The suite itself is `unittest`-based; Track 1 ran it: 116 OK.)
- **M7 workflow fix still unpushed** — patch at `~/workspace/tagger-prs/audit-fixes/m7-workflow.patch` (636 bytes; Track 5 re-verified `git apply --check` passes cleanly against de0942a, 5 Dec 2026). Local branch `fix/ci-and-doc-nits` (`e6f2125`) is the other copy; do not delete. Glenn must apply from browser/laptop (token lacks workflow scope).
- **Read-only compliance:** no commits, pushes, PRs, merges, or repo edits by this audit. The report lives at `~/workspace/your_files/sovereign-tagger-adversarial-audit-4-2026-12-05.md`; draft PR bodies at `~/workspace/tagger-prs/audit4/pr-bodies/`; track reports at `~/workspace/tagger-prs/audit4/track-reports/`. Nothing inside the repo was written.

---

## Appendix — Finding index (audit #4, new findings only)

| ID | Severity | Lens | Short title |
|---|---|---|---|
| T3-MAJ1 | MAJOR | Media | B2 with precision: no ThumbnailRepository; split fallback, unrotated artwork, no cache keys, no tests |
| T4-M1 | MAJOR | UI/Perf | Zero frame telemetry anywhere |
| T4-M2 | MAJOR | UI/Perf | No golden tests |
| T4-M3 | MAJOR | UI/Perf | Wave painter without RepaintBoundary (`tab_workbench.dart:1880`) |
| T6-M1 | MAJOR | MCP/Ghost | No golden tool-selection eval for the 12-intent Ghost surface |
| T6-M2 | MAJOR | MCP/Ghost | Model downloads have no read timeout (only `connectionTimeout` 20s/30s) |
| T6-M3 | MAJOR | MCP/Ghost | Whisper transcribe has no async `job_id` shape |
| S12 | MINOR | Security | WebView session never ends; no re-validation after redirect (re-filed, still open) |
| S13r | MINOR | Security | Stale XOR `0x53` claims in `.opencode/agents/sovereign-library-widget.md:87,107` |
| S14r | MINOR | Security | Boot-sweep failure still silent / Doctor entry dead in production |
| S6py | MINOR | Security | Python `spider.py:_get` redirect validation open (blocked by execution-risk flag) |
| N1 | MINOR | Security | pCloud OAuth implicit flow + unverified custom scheme |
| N2 | MINOR | Security | No user-auth binding on Keystore vault keys |
| N3 | MINOR | Security | Tapjacking controls absent |
| N4 | MINOR | Security | CI: tag pins, M7 still open, zero secret/SBOM/manifest gates |
| N5 | MINOR | Security | 16 KB: no readelf gate; FFmpegKit AAR alignment unverified |
| N6 | MINOR | Security | OSS Pack 9 license/SBOM gate greenfield; GPL carve-out needed |
| T3-M1 | MINOR | Media | +faststart missing on stream-copy MP4/M4A outputs |
| T3-M2 | MINOR | Media | No cover-art cap on Id3Tagger artwork writes |
| T3-M3 | MINOR | Media | Whisper download: no Range resume, no disk-space check |
| T3-M4 | MINOR | Media | No wall-clock timeout on Dart-side FFmpeg jobs (also T6-m3) |
| T3-M5 | MINOR | Media | No <500 ms abort-latency test, no PCM MD5 invariance test |
| T3-M6 | MINOR | Media | Voice capture uses `MIC`, not `VOICE_RECOGNITION` |
| T3-M7 | MINOR | Media | No VAD/Silero gating before Whisper |
| T3-M8 | MINOR | Media | No batch resume persistence for large tag batches |
| T3-M9 | MINOR | Media | No LRC export of Whisper segments; timestamps thrown away |
| T4 minors (9) | MINOR | UI/Perf | No 16 KB ELF gate in CI; JSON-path costs; analyze `--no-fatal-infos`; no benchmark harness; onTrimMemory EmbeddingGemma-only; 16 bare `pumpAndSettle()`; 15 sequential EQ prefs writes; raw Thread per platform call; animated blur on Mali-G57 |
| T5-Q8R | MINOR | Data/CI/QA | Huge `limit` passes unclamped into `ytsearch{limit}:` (`bridge.py:405–416`) |
| T6-m1 | MINOR | MCP/Ghost | IS_PENDING orphans on export failure; unchecked `update()`; no `.tmp`/rename on legacy branches |
| T6-m2 | MINOR | MCP/Ghost | Ghost errors are prose, no valid-ID echo |
| T6-m3 | MINOR | MCP/Ghost | No wall-clock timeout on FFmpeg jobs (same gap as T3-M4 — one fix) |

**Still open from audit #3 (carried, not re-counted):** C1–C4 (MAJOR, workflow-gated), Q2 + Q10 (MAJOR, builds W2-11/W2-16 not built), C5–C9 (MINOR, workflow-gated), S9/S15 (standing decisions).

*Report saved: `~/workspace/your_files/sovereign-tagger-adversarial-audit-4-2026-12-05.md`. Track reports: `~/workspace/tagger-prs/audit4/track-reports/track2-security.md`, `track3-media.md` (full text); T1/T4/T5/T6 per the coordinator's session record of their delivered reports. Draft PR bodies: `~/workspace/tagger-prs/audit4/pr-bodies/`.*
