// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/playback_fx.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const preferences = MethodChannel('plugins.flutter.io/shared_preferences');
  const audioFx = MethodChannel('com.sovereign.tagger/audio_fx');

  final values = <String, Object>{
    for (var i = 0; i < 15; i++) 'flutter.eq15_band_$i': 0.0,
  };
  var setDoubleCalls = 0;
  var nativeCalls = 0;
  String? failKey;
  bool nativeResult = true;

  List<double> curve() => List<double>.generate(15, (i) => (i - 7).toDouble());

  List<double?> persisted() => List<double?>.generate(
        15,
        (i) => values['flutter.eq15_band_$i'] as double?,
      );

  Future<void> installMocks() async {
    SharedPreferences.resetStatic();
    values.clear();
    for (var i = 0; i < 15; i++) {
      values['flutter.eq15_band_$i'] = 0.0;
    }
    setDoubleCalls = 0;
    nativeCalls = 0;
    failKey = null;
    nativeResult = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(preferences, (call) async {
      if (call.method == 'getAll') return Map<String, Object>.from(values);
      final args = call.arguments as Map<Object?, Object?>;
      final key = args['key'] as String;
      if (call.method == 'remove') {
        values.remove(key);
        return true;
      }
      if (call.method == 'setDouble') {
        if (key == failKey) {
          failKey = null;
          return false;
        }
        setDoubleCalls++;
        values[key] = args['value'] as double;
        return true;
      }
      throw StateError('Unexpected preferences method ${call.method}');
    });
    messenger.setMockMethodCallHandler(audioFx, (call) async {
      if (call.method != 'saveEqPreset') return null;
      nativeCalls++;
      final args = call.arguments as Map<Object?, Object?>;
      final gains = (args['gainsDb'] as List<Object?>)
          .map((value) => (value as num).toDouble())
          .toList();
      for (var i = 0; i < 15; i++) {
        values['flutter.eq15_band_$i'] = gains[i];
      }
      return nativeResult;
    });
  }

  setUp(installMocks);

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(preferences, null);
    messenger.setMockMethodCallHandler(audioFx, null);
    SharedPreferences.resetStatic();
  });

  test('saveEqPresetBands is one native call and zero per-band writes', () async {
    await PlaybackFx.saveEqPresetBands(curve());
    expect(nativeCalls, 1);
    expect(setDoubleCalls, 0);
    expect(persisted(), curve());
    final prefs = await SharedPreferences.getInstance();
    expect(
      List<double?>.generate(15, (i) => prefs.getDouble('eq15_band_$i')),
      curve(),
    );
  });

  test('saveEqPresetBands falls back to per-band writes when native returns false',
      () async {
    nativeResult = false;
    await PlaybackFx.saveEqPresetBands(curve());
    expect(nativeCalls, 1);
    expect(setDoubleCalls, 15);
    expect(persisted(), curve());
  });

  test('saveEqPresetBands falls back to per-band writes when the channel is absent',
      () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioFx, null);
    await PlaybackFx.saveEqPresetBands(curve());
    expect(setDoubleCalls, 15);
    expect(persisted(), curve());
  });

  test('fallback rollback restores the previous preset when a band write fails',
      () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioFx, null);
    failKey = 'flutter.eq15_band_7';
    await expectLater(
      PlaybackFx.saveEqPresetBands(curve()),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('previous preset restored'),
        ),
      ),
    );
    expect(persisted(), List<double?>.filled(15, 0.0));
  });
}
