// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/audio_handler.dart';
import 'package:sovereign_tagger/core/playback_fx.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  TransportCallbacks countingCallbacks() => TransportCallbacks(
        play: () async {},
        pause: () async {},
        stop: () async {},
        next: () async {},
        previous: () async {},
        seek: (_) async {},
        skipToIndex: (_) async {},
        isPlaying: () => false,
        wantPlaying: () => false,
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.sovereign.tagger/widget'),
      (_) async => null,
    );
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
    AudioService.resetGlobalListenerForTest();
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.sovereign.tagger/widget'),
      null,
    );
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

  test('second initializeGlobalListener is a no-op', () async {
    expect(AudioService.globalListenerInitialized, isFalse);
    await AudioService.initializeGlobalListener();
    expect(AudioService.globalListenerInitialized, isTrue);

    final loopModes = <LoopMode>[];
    final subscription =
        AudioService.player.loopModeStream.listen(loopModes.add);
    addTearDown(subscription.cancel);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    loopModes.clear();

    AudioService.repeatMode.value = PlaybackRepeat.all;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loopModes, <LoopMode>[LoopMode.all]);

    await AudioService.initializeGlobalListener();
    expect(AudioService.globalListenerInitialized, isTrue);

    loopModes.clear();
    AudioService.repeatMode.value = PlaybackRepeat.off;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loopModes, <LoopMode>[LoopMode.off]);
  });

  test('second handler does not double-deliver; dispose cancels subscriptions',
      () async {
    final player = AudioService.player;

    final first = SovereignAudioHandler(player, countingCallbacks());
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(first.subscriptionCount, 5);
    expect(first.isDisposed, isFalse);

    var firstDeliveries = 0;
    first.playbackState.listen((_) => firstDeliveries++);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final firstBaseline = firstDeliveries;
    first.refreshState();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(firstDeliveries - firstBaseline, 1);

    final second = SovereignAudioHandler(player, countingCallbacks());
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(second.subscriptionCount, 5);
    expect(first.subscriptionCount, 5);

    var secondDeliveries = 0;
    second.playbackState.listen((_) => secondDeliveries++);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final secondBaseline = secondDeliveries;
    final firstBefore = firstDeliveries;
    second.refreshState();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(secondDeliveries - secondBaseline, 1);
    expect(firstDeliveries, firstBefore);

    first.dispose();
    expect(first.isDisposed, isTrue);
    expect(first.subscriptionCount, 0);
    expect(second.subscriptionCount, 5);
    first.dispose();
    second.dispose();
    expect(second.isDisposed, isTrue);
    expect(second.subscriptionCount, 0);
  });

  test('failed first init leaves the guard unset; retry recovers and attaches listeners',
      () async {
    expect(AudioService.globalListenerInitialized, isFalse);

    PlaybackFx.initOverrideForTest = (_) async {
      throw StateError('forced PlaybackFx.init failure');
    };
    addTearDown(() => PlaybackFx.initOverrideForTest = null);

    await expectLater(
      AudioService.initializeGlobalListener(),
      throwsStateError,
    );
    expect(AudioService.globalListenerInitialized, isFalse);

    PlaybackFx.initOverrideForTest = null;
    await AudioService.initializeGlobalListener();
    expect(AudioService.globalListenerInitialized, isTrue);

    final loopModes = <LoopMode>[];
    final subscription =
        AudioService.player.loopModeStream.listen(loopModes.add);
    addTearDown(subscription.cancel);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    loopModes.clear();

    AudioService.repeatMode.value = PlaybackRepeat.all;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loopModes, contains(LoopMode.all));

    await AudioService.initializeGlobalListener();
    expect(AudioService.globalListenerInitialized, isTrue);

    loopModes.clear();
    AudioService.repeatMode.value = PlaybackRepeat.off;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loopModes, contains(LoopMode.off));
  });
}
