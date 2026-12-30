# Sovereign Tagger — Headset Controls Audit + Feature Spec

**Date:** 29 Dec 2026 · **Leg:** read-only audit + spec (no code changed)
**Direction (Glenn, 29 Dec ~10:42 CST):** "Then we must get more features to the headset controls and other things we may have missed."
**Repo:** GhostMan612/sovereign_tagger (public, GPLv3)

> **Build status (29 Dec 2026):** §5 steps 1–2 (fix pack + session completeness) shipped in PR #239 (`ed5f5371`). Steps 3–4 (opt-in auto-resume on reconnect, QS tile + app shortcuts) shipped round 2 in PR #240 (`a139136e`) on Glenn's "You decide best" with spec defaults (auto-resume default OFF). Round 3 (Glenn, 29 Dec 19:16 CST: "triple press for next and double press for previous" — inverted vs convention, built as ordered): multi-press counting in `SovereignAudioHandler.click`, Settings toggle default ON. Spike correction to §2/G2–G3: audio_service 0.18.19 overrides `onMediaButtonEvent`, returns handled, and collapses every raw HEADSETHOOK/PLAY_PAUSE press to `click(media)` — the platform double-tap decoder never runs, so double press was two play/pause toggles (Glenn's wired USB headset: single worked, double/triple couldn't change songs). Dedicated next/previous buttons and transport skip (notification/Wear) stay standard. Steps 5 + 7 (Android Auto/voice, volume-key/intent API) and long-press remain parked on Glenn's usage calls (§7). Moto G device legs (§6) still owed — primary proof target is Glenn's wired USB headset (single/double/triple), Bluetooth secondary.

## 0. Ground truth before the audit

- **Live main (verified 29 Dec via `gh api`): `a4ab2939`** — "docs(qa): record the rotation survival run (#238)". **0 open PRs** (#190 is gone from the open list — merged or closed since 11 Dec; not re-litigated here).
- **Canonical clone `~/workspace/repos/sovereign_tagger` is 21 commits behind** at `d2e6cc0e` (ref-file read). No fetch was run (read-only leg).
- Of the 21 commits, the audit-relevant files that changed are `AndroidManifest.xml`, `MainActivity.kt`, `lib/main.dart`, `lib/screens/main_shell.dart`, `pubspec.yaml` — those were audited at **live main `a4ab2939`** via `gh api` contents. `lib/core/audio_handler.dart` and `lib/core/playback_fx.dart` did **not** change in those 21 commits (verified from the compare file list), so clone copies are live-main truth.
- **Codex Brain routed first** (`~/brain.md` → `~/workspace/codex-brain/INDEX.md`): there is **no media-session / headset / audio-focus node** in the vault — that is a Brain gap to spec, not improvise over. Nearest nodes read: `vault/kotlin/typed-fgs-manifest-5-second-rule.md` (mediaPlayback FGS type needs an active MediaSession; declare both FGS permissions) and `vault/kotlin/notifications-expedited-workmanager.md`. Implementation should add a vault node when verified on device.
- Repo house rules read (`AGENTS.md`, `.blueprints/RULES.md` head): shell gate during plans, stage by explicit path, synthetic fixtures only. This leg ran no builds/tests.
- PR-M block noted: `spider.py`/`updater.py` not encountered in this surface; untouched.

Labels: **verified** = read in code/live main this leg · **assumed** = framework/library behavior from docs, not device-tested · **untested** = needs the Moto G legs in §6.

---

## 1. Current state (verified, file:line)

### 1.1 Media session / notification (audio_service 0.18.19, just_audio 0.10.6, audio_session 0.2.4 — live `pubspec.yaml:25-27`)

- `SovereignAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler` — `lib/core/audio_handler.dart:36`.
- Notification/lockscreen controls: **skipToPrevious · play/pause · skipToNext · stop**, compact indices `[0,1,2]` — `audio_handler.dart:125-133`.
- System actions advertised: **seek, seekForward, seekBackward, skipToQueueItem** — `audio_handler.dart:134-139`. No `setRepeatMode`, no `setShuffleMode`, no `fastForward`/`rewind` buttons.
- Handler overrides: play/pause/stop/seek/skipToNext/skipToPrevious/skipToQueueItem/setSpeed — `audio_handler.dart:178-198`. **Not overridden:** `setRepeatMode`, `setShuffleMode`, `onCustomAction`, `playFromMediaId`, `playFromSearch`, `playFromUri`, `onTaskRemoved`, `onNotificationDeleted`, `fastForward`, `rewind` (SeekHandler mixin supplies default seek-forward/backward behavior — assumed from package docs).
- `PlaybackState` broadcast carries position/buffered/speed/queueIndex but **no repeatMode/shuffleMode fields** — `audio_handler.dart:122-150`. External controllers (headset display, Wear, Auto, QS media player) cannot see or toggle repeat/shuffle even though both exist in-app.
- Queue is synced to the session (`syncQueue`, `audio_handler.dart:166-168`; caller `main_shell.dart:438-446` live) and now-playing metadata incl. art URI + duration (`updateNowPlaying`, `audio_handler.dart:170-175`; caller `main_shell.dart:448-455` live). Queue items carry title/artist/album only — no art/duration per item (`main_shell.dart:442-444` live).
- Init config (live `main_shell.dart:407-428`): channel `com.sovereign.tagger.audio`, `androidNotificationOngoing: true`, **`androidStopForegroundOnPause: true`**, icon `mipmap/ic_launcher`. No fastForward/rewind interval customization (library defaults, assumed 10 s).
- Transport wiring is real: play=`resume`, pause, stop=`stopPlayer`, next/previous, seek, skipToIndex=`playIndex`, `wantPlaying` gate — live `main_shell.dart:410-420`.

### 1.2 Audio focus / interruptions (better than most)

- `AudioSessionConfiguration.music()` — `audio_handler.dart:66-67`.
- Interruption handling is custom and correct-shaped: **duck to 25%** and restore; **pause on pause-type interruption, auto-resume only if `_wasInterrupted && wantPlaying`** — `audio_handler.dart:71-103`.
- **Becoming-noisy pause** (headphone unplug / Bluetooth disconnect): `audio_handler.dart:105-108`. Unconditional `transport.pause()` — also fires when already paused (harmless; `pause()` sets `_wantPlaying=false`, live `main_shell.dart:936-937` — side effect: unplugging while paused-by-interruption cancels the pending auto-resume; minor, noted in §3).
- just_audio created with `handleInterruptions: false` (clone `main_shell.dart:96,99`) — no double-handling with the custom logic. Good.
- **⚠️ Duck-volume conflict (verified code paths, untested on device):** the handler ducks by calling `player.setVolume()` directly (`audio_handler.dart:75-76,88`), but `PlaybackFx._pushVolume()` also owns `player.setVolume()` as `rgVolume × fadeFactor × sleepFactor` (`lib/core/playback_fx.dart:280-290`) and pushes on position ticks (when crossfade > 0), index change, sleep-factor change, and ReplayGain apply. A duck can be stomped back to full volume mid-navigation-prompt, and unduck restores a stale `_preDuckVolume`, stomping the ReplayGain volume. This is a bug-class gap, not a feature.

### 1.3 Native side (live main)

- Manifest (live `AndroidManifest.xml`): `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MEDIA_PLAYBACK` (lines 27-28), `AudioService` service `foregroundServiceType="mediaPlayback"`, exported, `MediaBrowserService` intent (lines 70-76), `MediaButtonReceiver` for `MEDIA_BUTTON` (lines 78-85). This matches the Codex Brain typed-FGS node.
- **No `POST_NOTIFICATIONS` permission anywhere** (verified grep, lib + android + manifest). On Android 13+ (Moto G 2025 runs Android 16) the media notification/lockscreen controls are suppressed until the user grants it in system settings; the QS media player still works via the session (assumed framework behavior). Nothing in-app ever asks.
- **Zero own-code headset/Bluetooth/media-key handling** (verified grep over `lib/` + `android/app/src/main`): no `KEYCODE_MEDIA_*`, no `dispatchKeyEvent`/`onKeyDown`, no Bluetooth receiver, no `ACTION_AUDIO_BECOMING_NOISY` receiver (audio_session covers noisy), no volume-key handling. Everything rides on the audio_service session + framework defaults.
- `MainActivity.kt` (live, 894 lines): method/event channels only (yt-dlp, id3, storage, spider, widget, sfx, pcm recorder, whisper, embeddings, audio_fx, biometric, pcloud). No media-session code of its own.
- **Home-screen widget exists** and is better than expected: `SovereignWidgetProvider.kt` — prev / play-pause / next buttons sending `ACTION_MEDIA_BUTTON` key events to the audio_service `MediaButtonReceiver` (lines 52-54, 63-70), state pushed from Dart (`main_shell.dart:457-466` live). Caveat (assumed): if the app process is dead, those broadcasts reach a receiver whose Dart handler was never built — buttons likely no-op until the app is opened once. Device leg owed.
- No Android Auto metadata (`com.google.android.gms.car.application` / `automotive_app_desc.xml` absent — verified res listing), no `TileService`, no app shortcuts (`shortcuts.xml` absent), no external control intent API.

### 1.4 In-app features that exist but are not exposed externally (verified)

- **Repeat (off/all/one)** — `main_shell.dart:117` live, player UI `tab_player.dart:566-579`. Not in session state/actions.
- **Shuffle** — `main_shell.dart:118` live, UI `tab_player.dart:547-550`. Not in session state/actions.
- **Sleep timer + sleep-at-end-of-track** with 20 s fade-out — live `main_shell.dart:120-121,202-233`, UI `tab_player.dart:598-693`. Not headset/notification accessible.
- **Playback speed** — `speedFactor` persisted, UI `tab_player.dart:719`; handler `setSpeed` exists (`audio_handler.dart:197`) so controllers that send speed (Wear/Auto) already work, but no headset gesture reaches it.
- **Favorites** — `lib/core/playlists.dart:33,219-224` (`toggleFavorite`), GhostBrain voice "favorite this" exists in-app. No notification custom action, no rating, no headset path.
- **GhostBrain voice commands** in-app (play/pause/next/shuffle/repeat/sleep/favorite — `lib/services/ghost_brain.dart:800`). Long-press headset button goes to the system assistant, not GhostBrain (no `playFromSearch`/voice-interaction service).

---

## 2. Gap table — headset-control expectations

| # | Expectation | State | Evidence |
|---|---|---|---|
| G1 | Single headset-button click = play/pause | **Present (assumed)** | Session + MediaButtonReceiver wired (§1.1, §1.3); framework maps HEADSETHOOK/PLAY_PAUSE single tap. Untested on Moto G. |
| G2 | Double click = next track | **Present (assumed)** | Framework default since API 27: double-tap HEADSETHOOK/PLAY_PAUSE → skip-to-next (Android Developers, MediaSessionCompat.Callback). Handler implements skipToNext. Untested. |
| G3 | Triple click = previous track | **Missing** | No framework default for triple-tap; no own media-button handling (§1.3). Needs custom key-event interception — see §4.3 for why this is the hard one. |
| G4 | Long-press headset button | **Missing (system default)** | Goes to system assistant. No `playFromSearch`, no voice-interaction service, no custom long-press handling. |
| G5 | Dedicated next/prev headset keys (AVRCP) | **Present (assumed)** | KEYCODE_MEDIA_NEXT/PREVIOUS → session skipToNext/Previous, both implemented. Untested with a real Bluetooth headset. |
| G6 | FF/REW headset keys seek ±10 s | **Partial** | seekForward/seekBackward advertised (`audio_handler.dart:136-137`) with SeekHandler defaults (assumed continuous seek); no fastForward/rewind one-shot buttons in notification; interval not customized. |
| G7 | Pause on unplug / BT disconnect | **Present (verified code)** | becomingNoisy → pause (`audio_handler.dart:105-108`). |
| G8 | Resume on plug-in / BT reconnect | **Missing** | No plug/reconnect receiver anywhere (§1.3). Many players offer opt-in auto-resume. |
| G9 | Call / other-app interruption: duck or pause + resume | **Present, with bug** | §1.2 — logic present; duck volume fights PlaybackFx volume ownership. |
| G10 | Volume-key long-press skip (screen off) | **Missing** | No key handling at all (§1.3). Note: stock Android does not offer this to apps without accessibility-service tricks — see §4.6, likely spec-and-decline. |
| G11 | Repeat/shuffle from headset, Wear, Auto, QS | **Missing** | Exists in-app, not exposed (§1.4). Pure Dart fix. |
| G12 | Favorite/like from headset/notification | **Missing** | Favorites exist in-app (§1.4); no custom action / rating exposed. |
| G13 | Sleep timer from headset/notification | **Missing** | Exists in-app (§1.4); no custom action. |
| G14 | Speed change from headset | **Partial** | `setSpeed` implemented; no gesture/custom action reaches it. |
| G15 | Queue browse + skip-to-item externally | **Partial** | Queue synced + skipToQueueItem advertised; items lack art/duration; no `playFromMediaId` for Auto/Wear browsing. |
| G16 | Android Auto basics | **Missing** | MediaBrowserService intent present (library), but no car metadata, no browse tree (`onGetChildren`/`subscribeToChildren` not implemented), no `playFromMediaId/Search`. Auto will show the app with an empty/broken browse (assumed). |
| G17 | Wear OS media controls | **Partial (assumed)** | Session state is what Wear renders; repeat/shuffle/favorite absence (G11/G12) is the gap. No Wear-specific code needed for basics. |
| G18 | Lockscreen/notification controls visible on Android 13+ | **At risk** | No `POST_NOTIFICATIONS` request (§1.3). QS media player unaffected (assumed). |
| G19 | Controls survive pause / swipe-away / task removal | **Partial** | `androidStopForegroundOnPause: true` + ongoing notification; `onTaskRemoved`/`onNotificationDeleted` not overridden (library defaults, assumed stop). Headset play after swipe-away likely dead until app reopened. Device leg owed. |
| G20 | Widget buttons from cold start | **Partial (assumed)** | Widget exists (§1.3); cold-process buttons likely no-op. |

### Adjacent sweep ("other things we may have missed") — tight list

- **Quick-settings tile:** missing. A TileService toggling play/pause + showing track is cheap Kotlin and pairs with headset use (pocket control without unlocking).
- **App shortcuts:** missing. Long-press launcher icon → Resume / Shuffle all / Favorites / Sleep 30. Cheap XML + intent handling.
- **External intent API (Tasker/automation):** missing. A documented broadcast/activity intent for play/pause/next/prev/favorite would let Glenn automate; must be signature-gated or opt-in (any app could otherwise drive playback).
- **Notification custom actions:** the notification shows only prev/play-pause/next/stop. Favorite + sleep + repeat are the natural adds (G11–G13) — Android 13+ media notifications render custom actions from the session.
- **Now-playing art in queue/Auto:** queue items have no artUri/duration (§1.1) — cheap enrichment when art cache exists.
- **Bluetooth device-name / route awareness:** no `AudioDeviceCallback`; e.g. different EQ/volume per headset is possible later — parked, not headset *controls*.
- **Hearing-safety / max-volume on connect:** system handles; skip.

---

## 3. Fixes before features (small, high value)

1. **Duck-volume ownership (G9 bug).** Route ducking through PlaybackFx as a fourth factor (`_duckFactor`) instead of `player.setVolume` in the handler. Files: `lib/core/playback_fx.dart`, `lib/core/audio_handler.dart:71-103`. Dart-only.
2. **POST_NOTIFICATIONS request (G18).** Declare in manifest + request via permission_handler at first playback (not cold start), with a settings deep-link fallback. Files: `AndroidManifest.xml`, `lib/screens/main_shell.dart` (init path). Dart + manifest.
3. **Becoming-noisy side effect (§1.2).** Only pause + clear `_wantPlaying` if actually playing, so unplug-while-interrupted doesn't cancel auto-resume. One-line guard in `audio_handler.dart:105-108`.
4. **Queue item enrichment (G15).** Add artUri + duration to `buildItem` calls in `_syncHandlerQueue` where `_info`/art cache already has them.

---

## 4. Feature options + recommendation per gap

### 4.1 Expose repeat + shuffle to the session (G11) — **recommended, do first**
- Options: (a) full two-way: broadcast `repeatMode`/`shuffleMode` in `PlaybackState`, add `MediaAction.setRepeatMode/setShuffleMode` to systemActions, override `setRepeatMode`/`setShuffleMode` in the handler writing back to `AudioService.repeatMode/isShuffle`; (b) broadcast-only (display, no control).
- Recommendation: **(a)** — audio_service supports both directions on Android (package docs); pure Dart in `audio_handler.dart` + a `TransportCallbacks` extension in `main_shell.dart`. Unlocks Wear/Auto/QS toggles and is a prerequisite for any headset gesture mapping to repeat/shuffle.
- Glenn decision: none really — behavior mirrors in-app state. Default: on.

### 4.2 Favorite + sleep + speed as custom actions (G12, G13, G14) — **recommended**
- Options: (a) notification custom actions (heart, moon, speed) via `MediaControl.custom` + `onCustomAction`; (b) rating-based favorite (`setRating`, heart in Auto/Wear); (c) both.
- Recommendation: **(a) now, (b) with Android Auto (§4.5)**. Custom actions render in the Android 13+ media notification and are reachable by Wear; favorite toggles `PlaylistStore.toggleFavorite(currentPath)`; sleep cycles 0→15→30→45→60→end-of-track; speed cycles 1.0→1.25→1.5→2.0→0.75. All Dart: `audio_handler.dart` + callbacks into `main_shell.dart` statics that already exist.
- Glenn decisions: which actions in the notification (space is limited — recommend favorite + sleep; speed optional), sleep cycle steps, speed steps.

### 4.3 Triple-click = previous, long-press mapping (G3, G4) — **the hard one, spec carefully**
- Reality check (verified from Android docs): framework gives single=play/pause and double=next for free (API 27+). Triple-click-previous and custom long-press are **not** framework defaults, and audio_service exposes no media-button-event hook to Dart. Options:
  - (a) **Native interception:** own `MediaButtonReceiver`/session callback in Kotlin ahead of audio_service's, counting HEADSETHOOK presses in a ~300–400 ms window, translating triple→`KEYCODE_MEDIA_PREVIOUS`, forwarding everything else untouched. Risk: fighting the library's receiver ordering; double-click-next must not double-fire (framework also converts). Needs careful device testing; possible only by replacing/wrapping the library receiver in the manifest.
  - (b) **Accept framework behavior** (single/double only) and put "previous" on a custom action / widget / tile instead.
  - (c) **Accessibility-service key capture** — powerful (also unlocks G10) but a big permission/Play-policy surface; not recommended for a public GPL app without Glenn explicitly wanting it.
- Recommendation: **(b) now; (a) as a scoped spike** only if Glenn actually uses a one-button wired headset daily. If (a): Kotlin-only, `android/app/src/main/kotlin/com/sovereigntagger/` new receiver + manifest receiver swap; gesture map configurable in Settings.
- Glenn decisions: does triple-click matter on his actual headset(s)? Long-press → GhostBrain voice, assistant (default), or seek?

### 4.4 Auto-resume on plug-in / Bluetooth reconnect (G8) — **recommended, opt-in**
- Options: (a) `AudioDeviceCallback` (Kotlin) → method channel → resume if `wantPlaying`-was-true when disconnected; (b) `ACTION_HEADSET_PLUG` + Bluetooth ACL receivers (older, more permissions); (c) audio_session device stream if exposed (check package — assumed not).
- Recommendation: **(a)**, gated by a Settings toggle **default OFF** (autoplay surprises are hostile), resume only if playback was interrupted by the disconnect (pair with G7 state), never cold-start playback from nothing.
- Files: new Kotlin callback in `MainActivity.kt` or a small `HeadsetRouteBridge.kt`, channel handler + setting in Dart.
- Glenn decision: default on/off (recommend off), wired-only vs Bluetooth too.

### 4.5 Android Auto basics (G16, G15, G17) — **recommended if Glenn drives with it**
- Needs: car metadata (`com.google.android.gms.car.application` meta-data + `automotive_app_desc.xml`), browse tree (`subscribeToChildren`/`onGetChildren` equivalent in audio_service: `getChildren`), `playFromMediaId`, `playFromSearch` (voice "play X on Sovereign Tagger"), rating favorite (4.2b). Browse roots: Queue / Favorites / Recently played / Playlists — all already exist as data (`playlists.dart`).
- Effort: medium, all Dart + 2 XML files. No Kotlin. Wear OS improves for free via the same session completeness.
- Glenn decision: is Auto used at all? If not, defer — but `playFromSearch` alone also helps Assistant/headset long-press voice.

### 4.6 Volume-key long-press skip, screen off (G10) — **spec-and-decline candidate**
- Stock Android gives apps no screen-off volume-key hook. Routes: accessibility service (policy/permission heavy), or nothing. Recommendation: **decline** unless Glenn explicitly wants the accessibility route; QS tile + widget + headset double-click cover most pocket control.
- Glenn decision: confirm decline, or authorize accessibility exploration.

### 4.7 QS tile + app shortcuts + external intent API (adjacent) — **cheap wins**
- QS TileService (Kotlin, ~1 file): tap = play/pause, long-press = open app, subtitle = track. Sends media-button intents like the widget already does (`SovereignWidgetProvider.kt:63-70` pattern).
- App shortcuts (XML + MainActivity intent handling): Resume, Shuffle all, Favorites, Sleep 30.
- External intent API: opt-in setting, documented actions; recommend **off by default**, no exported receiver until Glenn asks.
- Glenn decisions: tile yes/no, shortcut set, intent API yes/no.

### 4.8 Session survival polish (G19, G20)
- Override `onTaskRemoved`/`onNotificationDeleted` deliberately (stop vs keep session), consider `androidStopForegroundOnPause: false` trade-off (persistent FGS vs swipe-away death), and widget cold-start behavior. Mostly config + two overrides in Dart; behavior choice is Glenn's: swipe-away = stop everything (current assumed) vs keep playing.

---

## 5. Recommended build order (for Glenn to pick from)

1. **Fix pack (§3):** duck-volume ownership, POST_NOTIFICATIONS, noisy guard, queue enrichment. Small, Dart+manifest.
2. **Session completeness (§4.1 + §4.2):** repeat/shuffle two-way, favorite/sleep(/speed) custom actions. Pure Dart, unlocks Wear/QS/notification.
3. **Auto-resume on reconnect (§4.4):** opt-in toggle, small Kotlin bridge.
4. **Pocket controls (§4.7):** QS tile + app shortcuts.
5. **Android Auto + voice search (§4.5):** if Glenn uses Auto/Assistant.
6. **Triple-click spike (§4.3a):** only if one-button headset is daily reality.
7. Declined unless ordered: volume-key accessibility route (§4.6), external intent API (§4.7).

Each step is its own PR under the standing merge rule (CI green on head + MERGEABLE/CLEAN, squash, prune after merge). Clone must sync to live main `a4ab2939` before implementation starts (21 commits behind — sync is Glenn/laptop or a named go-ahead, not done in this read-only leg).

## 6. Moto G device-test legs (owed for every claim marked assumed/untested)

Devices: Moto G 5G (2025, Android 16) primary; wired one-button headset + Bluetooth headset/earbuds.

1. Wired: single click play/pause · double click next (framework) · triple click (expect: nothing/pause-next artifact — record actual) · long-press (assistant?) · unplug while playing (pause) · replug (expect: no resume today).
2. Bluetooth: AVRCP play/pause/next/prev/FF/REW · disconnect pause · reconnect behavior · call interruption duck vs pause + resume · navigation-prompt duck with crossfade on and off (duck-bug repro, §3.1).
3. Screen off / lockscreen: controls visible? (POST_NOTIFICATIONS state recorded) · QS media player repeat/shuffle/favorite presence before/after §4.1-4.2.
4. Swipe-away notification + task removal while playing/paused → headset play after (G19).
5. Widget buttons: app warm vs process killed (G20).
6. Wear/Auto if available: browse, queue, repeat/shuffle, favorite, voice search (after §4.5).
7. Sleep timer + speed via notification custom actions (after §4.2); auto-resume toggle on/off (§4.4).

## 7. Decisions Glenn must make

1. Notification custom actions: favorite + sleep only, or + speed too? Sleep/speed cycle steps?
2. Auto-resume on plug/reconnect: build it? Default off (recommended)? Wired + Bluetooth or wired only?
3. Triple-click previous: spike the native interception, or accept framework single/double?
4. Long-press headset button: leave to Assistant, or aim it at GhostBrain (needs §4.5 voice work)?
5. Android Auto: used? Build browse + voice search, or defer?
6. Volume-key screen-off skip: confirm decline (accessibility route), or authorize?
7. QS tile + app shortcuts: build? Which shortcuts?
8. External intent API (Tasker): build opt-in, or skip?
9. Swipe-away behavior: stop everything (assumed current) vs keep session alive?
10. Build order §5 as proposed, or re-rank?

---

*Audit method: live main `a4ab2939` verified via `gh api`; changed audit files read at live main, unchanged files read in clone `d2e6cc0e`; greps over `lib/` + `android/app/src/main`; framework/library behavior from Android Developers + pub.dev audio_service docs. No code changed, no fetch, no builds.*
