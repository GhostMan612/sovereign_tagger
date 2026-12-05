// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/mic_level.dart';
import 'package:sovereign_tagger/core/voice_input.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('silence maps to zero amp', () {
    expect(micPeakToAmp(0), 0.0);
  });

  test('full-scale peak maps to one', () {
    expect(micPeakToAmp(32767), 1.0);
  });

  test('half-scale peak maps to half amp', () {
    expect(micPeakToAmp(16384), closeTo(0.5, 0.001));
  });

  test('negative peak maps by magnitude', () {
    expect(micPeakToAmp(-32767), 1.0);
    expect(micPeakToAmp(-16384), closeTo(0.5, 0.001));
  });

  test('over-full-scale peak clamps to one', () {
    expect(micPeakToAmp(40000), 1.0);
    expect(micPeakToAmp(-40000), 1.0);
  });

  test('non-positive full scale maps to zero', () {
    expect(micPeakToAmp(100, fullScale: 0), 0.0);
    expect(micPeakToAmp(100, fullScale: -5), 0.0);
  });

  test('amp bars keep at most 48 entries', () {
    var bars = const <double>[];
    for (var i = 0; i < 60; i++) {
      bars = pushAmpBar(bars, i / 60);
    }
    expect(bars.length, 48);
    expect(bars.first, closeTo(12 / 60, 0.001));
    expect(bars.last, closeTo(59 / 60, 0.001));
  });

  test('amp bar level clamps to unit range', () {
    expect(pushAmpBar(const <double>[], 1.5), <double>[1.0]);
    expect(pushAmpBar(const <double>[], -0.5), <double>[0.0]);
  });

  group('MicLevelBus', () {
    const pcmEventsChannel = 'com.sovereign.tagger/pcm_events';

    Future<void> emitPeak(int peak) {
      const codec = StandardMethodCodec();
      return TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
        pcmEventsChannel,
        codec.encodeSuccessEnvelope(peak),
        (_) {},
      );
    }

    Future<void> emitPcmError() {
      const codec = StandardMethodCodec();
      return TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
        pcmEventsChannel,
        codec.encodeErrorEnvelope(code: 'PCM_ERROR', message: 'mic stream died'),
        (_) {},
      );
    }

    Future<void> waitFor(bool Function() condition) async {
      for (var i = 0; i < 100 && !condition(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(condition(), isTrue);
    }

    test('amp notifier tracks values from the amplitude stream', () async {
      final bus = MicLevelBus.instance;
      final received = <double>[];
      final sub = bus.levels.listen(received.add);
      try {
        bus.start();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await emitPeak(16384);
        await emitPeak(32767);
        await waitFor(() => received.length == 2);
        expect(received.first, closeTo(0.5, 0.001));
        expect(received.last, closeTo(1.0, 0.001));
        expect(bus.amp.value, closeTo(1.0, 0.001));
      } finally {
        await sub.cancel();
        bus.stop();
      }
      expect(bus.amp.value, 0.0);
    });

    test('pcm_events error reaches levels and resets amp', () async {
      final bus = MicLevelBus.instance;
      final errors = <Object>[];
      final sub = bus.levels.listen((_) {}, onError: errors.add);
      try {
        bus.start();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await emitPeak(16384);
        await waitFor(() => bus.amp.value > 0.4);
        expect(bus.amp.value, closeTo(0.5, 0.001));
        await emitPcmError();
        await waitFor(() => errors.isNotEmpty);
        expect(errors, hasLength(1));
        expect(errors.single, isA<PlatformException>());
        expect((errors.single as PlatformException).code, 'PCM_ERROR');
        expect(bus.amp.value, 0.0);
      } finally {
        await sub.cancel();
        bus.stop();
      }
    });

    test('VoiceInput exposes the bus amp as micLevel', () {
      final voice = VoiceInput();
      try {
        expect(voice.micLevel, same(MicLevelBus.instance.amp));
      } finally {
        voice.dispose();
      }
    });
  });
}
