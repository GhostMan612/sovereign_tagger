// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:audio_service/audio_service.dart' as audioservice;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/audio_handler.dart';
import 'package:sovereign_tagger/core/playback_fx.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.audio_session'),
      (call) async {
        if (call.method == 'getSession') return 1;
        return null;
      },
    );
    for (final name in <String>[
      'com.ryanheise.audio_session.events',
      'com.ryanheise.audio_session.events.interruption',
      'com.ryanheise.audio_session.events.becomingNoisy',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  tearDown(() {
    PlaybackFx.setDuckFactor(1.0);
    PlaybackFx.setSleepFactor(1.0);
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.audio_session'),
      null,
    );
    for (final name in <String>[
      'com.ryanheise.audio_session.events',
      'com.ryanheise.audio_session.events.interruption',
      'com.ryanheise.audio_session.events.becomingNoisy',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  test('duck factor scales the owned volume and unduck restores it', () {
    final baseline = PlaybackFx.effectiveVolume;
    expect(baseline, greaterThan(0));

    PlaybackFx.setDuckFactor(0.25);
    expect(PlaybackFx.duckFactor, 0.25);
    expect(PlaybackFx.effectiveVolume, closeTo(baseline * 0.25, 1e-9));

    PlaybackFx.setSleepFactor(0.5);
    expect(PlaybackFx.effectiveVolume, closeTo(baseline * 0.125, 1e-9));

    PlaybackFx.setDuckFactor(1.0);
    expect(PlaybackFx.effectiveVolume, closeTo(baseline * 0.5, 1e-9));

    PlaybackFx.setDuckFactor(2.0);
    expect(PlaybackFx.duckFactor, 1.0);
    PlaybackFx.setDuckFactor(-1.0);
    expect(PlaybackFx.duckFactor, 0.0);
    expect(PlaybackFx.effectiveVolume, 0.0);
  });

  test('repeat mode name mapping round-trips, group folds to all', () {
    expect(SovereignAudioHandler.repeatModeName(audioservice.AudioServiceRepeatMode.none), 'off');
    expect(SovereignAudioHandler.repeatModeName(audioservice.AudioServiceRepeatMode.one), 'one');
    expect(SovereignAudioHandler.repeatModeName(audioservice.AudioServiceRepeatMode.all), 'all');
    expect(SovereignAudioHandler.repeatModeName(audioservice.AudioServiceRepeatMode.group), 'all');
    expect(SovereignAudioHandler.repeatModeFromName('off'), audioservice.AudioServiceRepeatMode.none);
    expect(SovereignAudioHandler.repeatModeFromName('one'), audioservice.AudioServiceRepeatMode.one);
    expect(SovereignAudioHandler.repeatModeFromName('all'), audioservice.AudioServiceRepeatMode.all);
    expect(SovereignAudioHandler.repeatModeFromName('bogus'), audioservice.AudioServiceRepeatMode.none);
  });

  test('session exposes repeat/shuffle and dispatches custom actions', () async {
    var repeat = 'off';
    var shuffle = false;
    var favorite = false;
    var favoriteToggles = 0;
    var sleepCycles = 0;

    final handler = SovereignAudioHandler(
      AudioService.player,
      TransportCallbacks(
        play: () async {},
        pause: () async {},
        stop: () async {},
        next: () async {},
        previous: () async {},
        seek: (_) async {},
        skipToIndex: (_) async {},
        isPlaying: () => false,
        wantPlaying: () => false,
        repeatMode: () => repeat,
        setRepeatMode: (mode) async => repeat = mode,
        isShuffle: () => shuffle,
        setShuffle: (enabled) async => shuffle = enabled,
        isFavorite: () => favorite,
        toggleFavorite: () async {
          favoriteToggles++;
          favorite = !favorite;
        },
        cycleSleep: () async => sleepCycles++,
      ),
    );
    addTearDown(handler.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 200));

    handler.refreshState();
    var state = await handler.playbackState.first;
    expect(state.repeatMode, audioservice.AudioServiceRepeatMode.none);
    expect(state.shuffleMode, audioservice.AudioServiceShuffleMode.none);
    expect(state.systemActions, contains(audioservice.MediaAction.setRepeatMode));
    expect(state.systemActions, contains(audioservice.MediaAction.setShuffleMode));
    final customNames = state.controls
        .where((c) => c.action == audioservice.MediaAction.custom)
        .map((c) => c.customAction!.name)
        .toList();
    expect(customNames, ['favorite', 'sleep']);
    expect(state.controls.first.androidIcon, 'drawable/ic_favorite_border');

    await handler.setRepeatMode(audioservice.AudioServiceRepeatMode.all);
    expect(repeat, 'all');
    state = await handler.playbackState.first;
    expect(state.repeatMode, audioservice.AudioServiceRepeatMode.all);

    await handler.setShuffleMode(audioservice.AudioServiceShuffleMode.all);
    expect(shuffle, isTrue);
    state = await handler.playbackState.first;
    expect(state.shuffleMode, audioservice.AudioServiceShuffleMode.all);

    await handler.setShuffleMode(audioservice.AudioServiceShuffleMode.none);
    expect(shuffle, isFalse);

    await handler.customAction('favorite', null);
    expect(favoriteToggles, 1);
    state = await handler.playbackState.first;
    expect(state.controls.first.androidIcon, 'drawable/ic_favorite');

    await handler.customAction('sleep', null);
    expect(sleepCycles, 1);

    await handler.customAction('unknown-action', null);
    expect(favoriteToggles, 1);
    expect(sleepCycles, 1);
  });

  test('auto-resume gating: opt-in + disconnect-paused only', () async {
    var playing = false;
    var enabled = false;
    var plays = 0;
    var pauses = 0;

    SovereignAudioHandler build() => SovereignAudioHandler(
          AudioService.player,
          TransportCallbacks(
            play: () async {
              plays++;
              playing = true;
            },
            pause: () async {
              pauses++;
              playing = false;
            },
            stop: () async => playing = false,
            next: () async {},
            previous: () async {},
            seek: (_) async {},
            skipToIndex: (_) async {},
            isPlaying: () => playing,
            wantPlaying: () => playing,
            autoResumeEnabled: () => enabled,
          ),
        );

    // Default OFF: disconnect pause + reconnect does not resume.
    var handler = build();
    addTearDown(handler.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    playing = true;
    handler.handleBecomingNoisy();
    expect(pauses, 1);
    expect(handler.pausedByDisconnect, isTrue);
    handler.handleRouteDeviceAdded();
    expect(plays, 0);

    // Opted in: reconnect resumes exactly once.
    enabled = true;
    handler.handleRouteDeviceAdded();
    expect(plays, 1);
    expect(handler.pausedByDisconnect, isFalse);
    handler.handleRouteDeviceAdded();
    expect(plays, 1);

    // No disconnect-pause recorded: reconnect never cold-starts.
    playing = false;
    handler.handleRouteDeviceAdded();
    expect(plays, 1);

    // Unplug while already paused records nothing (noisy guard).
    handler.handleBecomingNoisy();
    expect(pauses, 1);
    expect(handler.pausedByDisconnect, isFalse);
    handler.handleRouteDeviceAdded();
    expect(plays, 1);

    // Explicit user pause after disconnect clears the pending resume.
    playing = true;
    handler.handleBecomingNoisy();
    expect(handler.pausedByDisconnect, isTrue);
    await handler.pause();
    expect(handler.pausedByDisconnect, isFalse);
    handler.handleRouteDeviceAdded();
    expect(plays, 1);
  });

  test('sleep cycle walks 15/30/45/60/end-of-track/off', () {
    addTearDown(() => AudioService.setSleepTimer(0));
    AudioService.setSleepTimer(0);
    expect(AudioService.sleepTimerMinutes.value, 0);
    expect(AudioService.sleepAtEndOfTrack.value, isFalse);

    AudioService.cycleSleepTimer();
    expect(AudioService.sleepTimerMinutes.value, 15);
    AudioService.cycleSleepTimer();
    expect(AudioService.sleepTimerMinutes.value, 30);
    AudioService.cycleSleepTimer();
    expect(AudioService.sleepTimerMinutes.value, 45);
    AudioService.cycleSleepTimer();
    expect(AudioService.sleepTimerMinutes.value, 60);
    AudioService.cycleSleepTimer();
    expect(AudioService.sleepAtEndOfTrack.value, isTrue);
    expect(AudioService.sleepTimerMinutes.value, 0);
    AudioService.cycleSleepTimer();
    expect(AudioService.sleepAtEndOfTrack.value, isFalse);
    expect(AudioService.sleepTimerMinutes.value, 0);
  });
}
