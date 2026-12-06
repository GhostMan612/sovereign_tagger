// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/ghost_commands.dart';
import 'package:sovereign_tagger/tabs/tab_workbench.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const preferences = MethodChannel('plugins.flutter.io/shared_preferences');
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const audioWaveforms = MethodChannel('simform_audio_waveforms_plugin/methods');
  const audioFx = MethodChannel('com.sovereign.tagger/audio_fx');

  late Directory tempDir;
  late File mountedFile;
  final values = <String, Object>{};
  String? failKey;
  bool throwWrite = false;
  String? gatedKey;
  Completer<bool>? writeGate;
  bool gateStarted = false;

  Future<void> installMocks() async {
    SharedPreferences.resetStatic();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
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
          if (throwWrite) throw PlatformException(code: 'TEST_WRITE_FAILED');
          return false;
        }
        if (key == gatedKey) {
          gatedKey = null;
          gateStarted = true;
          if (!await writeGate!.future) return false;
        }
        values[key] = args['value'] as double;
        return true;
      }
      throw StateError('Unexpected preferences method ${call.method}');
    });
    messenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'getTempDirectory') return tempDir.path;
      return null;
    });
    messenger.setMockMethodCallHandler(audioWaveforms, (call) async => null);
    messenger.setMockMethodCallHandler(audioFx, (call) async {
      if (call.method == 'saveEqPreset') return null;
      return null;
    });
  }

  void clearMocks() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(preferences, null);
    messenger.setMockMethodCallHandler(storage, null);
    messenger.setMockMethodCallHandler(audioWaveforms, null);
    messenger.setMockMethodCallHandler(audioFx, null);
    SharedPreferences.resetStatic();
    GhostCommandBus.pendingWorkbenchCommand.value = null;
  }

  Future<void> pumpWorkbench(WidgetTester tester) async {
    GhostCommandBus.pendingWorkbenchCommand.value = WorkbenchCommand(
      filePath: mountedFile.path,
      task: WorkbenchTaskType.openEq,
    );
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TabWorkbench())));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(
      tester.takeException(),
      isNull,
      reason: 'WaveformStudio peak extraction must fail silently, never leak an error',
    );
    expect(find.byKey(const ValueKey('workbench_save_preset')), findsOneWidget);
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 50 && finder.evaluate().isEmpty; i++) {
      await tester.pump();
    }
    expect(finder, findsOneWidget);
  }

  Future<void> disposeWorkbench(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final disposeError = tester.takeException();
    expect(disposeError, isNull);
  }

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('w2_11_save_preset_');
    mountedFile = File('${tempDir.path}/sample.flac')..createSync();
    values.clear();
    failKey = null;
    throwWrite = false;
    gatedKey = null;
    writeGate = null;
    gateStarted = false;
    await installMocks();
  });

  tearDown(() {
    clearMocks();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('SAVE PRESET shows the saved snackbar after all 15 writes land', (tester) async {
    await pumpWorkbench(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('workbench_save_preset')));
    await tester.tap(find.byKey(const ValueKey('workbench_save_preset')));
    await pumpUntil(tester, find.textContaining('15-BAND EQ PRESET SAVED TO KERNEL'));

    for (var i = 0; i < 15; i++) {
      expect(values['flutter.eq15_band_$i'], 0.0);
    }
    await disposeWorkbench(tester);
  });

  testWidgets('SAVE PRESET snackbar waits for a held write before appearing', (tester) async {
    gatedKey = 'flutter.eq15_band_7';
    writeGate = Completer<bool>();
    await pumpWorkbench(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('workbench_save_preset')));
    await tester.tap(find.byKey(const ValueKey('workbench_save_preset')));
    for (var i = 0; i < 20 && !gateStarted; i++) {
      await tester.pump();
    }
    expect(gateStarted, isTrue);
    expect(find.textContaining('15-BAND EQ PRESET SAVED TO KERNEL'), findsNothing);
    expect(find.textContaining('PRESET SAVE FAILED'), findsNothing);

    writeGate!.complete(true);
    await pumpUntil(tester, find.textContaining('15-BAND EQ PRESET SAVED TO KERNEL'));
    expect(values['flutter.eq15_band_7'], 0.0);
    await disposeWorkbench(tester);
  });

  testWidgets('SAVE PRESET shows the failed snackbar when a write is rejected', (tester) async {
    failKey = 'flutter.eq15_band_3';
    await pumpWorkbench(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('workbench_save_preset')));
    await tester.tap(find.byKey(const ValueKey('workbench_save_preset')));
    await pumpUntil(tester, find.textContaining('PRESET SAVE FAILED'));
    expect(find.textContaining('previous preset restored'), findsOneWidget);
    await disposeWorkbench(tester);
  });

  testWidgets('SAVE PRESET shows the failed snackbar when a write throws', (tester) async {
    failKey = 'flutter.eq15_band_3';
    throwWrite = true;
    await pumpWorkbench(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('workbench_save_preset')));
    await tester.tap(find.byKey(const ValueKey('workbench_save_preset')));
    await pumpUntil(tester, find.textContaining('PRESET SAVE FAILED'));
    expect(find.textContaining('TEST_WRITE_FAILED'), findsOneWidget);
    await disposeWorkbench(tester);
  });
}
