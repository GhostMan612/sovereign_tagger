// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/audio_handler.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final loopModeCalls = <MethodCall>[];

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
    loopModeCalls.clear();
    for (var id = 0; id < 10; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('com.ryanheise.just_audio.methods.$id'),
        (call) async {
          if (call.method == 'setLoopMode') loopModeCalls.add(call);
          return null;
        },
      );
      messenger.setMockMethodCallHandler(
        MethodChannel('com.ryanheise.just_audio.events.$id'),
        (_) async => null,
      );
    }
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
    for (var id = 0; id < 10; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('com.ryanheise.just_audio.methods.$id'),
        null,
      );
      messenger.setMockMethodCallHandler(
        MethodChannel('com.ryanheise.just_audio.events.$id'),
        null,
      );
    }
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

    AudioService.repeatMode.value = PlaybackRepeat.all;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loopModeCalls.length, 1);

    await AudioService.initializeGlobalListener();
    expect(AudioService.globalListenerInitialized, isTrue);

    AudioService.repeatMode.value = PlaybackRepeat.off;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loopModeCalls.length, 2);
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
}
