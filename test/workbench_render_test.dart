// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/frame_telemetry.dart';
import 'package:sovereign_tagger/screens/settings_screen.dart';
import 'package:sovereign_tagger/widgets/pcm_wave_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ytdlp = MethodChannel('com.sovereign.tagger/ytdlp');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FrameTelemetry.instance.reset();
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(ytdlp, null);
    messenger.setMockMethodCallHandler(pathProvider, null);
    FrameTelemetry.instance.reset();
  });

  testWidgets('PcmWaveView isolates the wave CustomPaint behind a RepaintBoundary',
      (tester) async {
    final bars = ValueNotifier<List<double>>(
      List<double>.filled(48, 0.5),
    );
    addTearDown(bars.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: SizedBox(
              width: 400,
              height: 88,
              child: PcmWaveView(bars),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final paintFinder = find.descendant(
      of: find.byType(PcmWaveView),
      matching: find.byType(CustomPaint),
    );
    expect(paintFinder, findsOneWidget);
    final element = tester.element(paintFinder);
    expect(
      element.findAncestorWidgetOfExactType<RepaintBoundary>(),
      isNotNull,
    );
  });

  testWidgets('RESET FRAME BASELINE clears the Doctor baseline and refreshes it',
      (tester) async {
    FrameTelemetry.instance.record(
      'workbench',
      FrameTiming(
        vsyncStart: 0,
        buildStart: 1000,
        buildFinish: 9000,
        rasterStart: 9000,
        rasterFinish: 13000,
        rasterFinishWallTime: 13000,
      ),
    );
    FrameTelemetry.instance.record(
      'workbench',
      FrameTiming(
        vsyncStart: 0,
        buildStart: 1000,
        buildFinish: 13000,
        rasterStart: 13000,
        rasterFinish: 25000,
        rasterFinishWallTime: 25000,
      ),
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final sandbox = Directory.systemTemp.createTempSync('t4b_doctor_');
    addTearDown(() {
      if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
    });
    messenger.setMockMethodCallHandler(pathProvider, (call) async {
      if (call.method == 'getApplicationSupportDirectory') {
        return sandbox.path;
      }
      if (call.method == 'getApplicationDocumentsDirectory') {
        return sandbox.path;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(ytdlp, (call) async {
      if (call.method == 'runDoctor') {
        return jsonEncode(<String, dynamic>{
          'status': 'success',
          'ytdlp_version': '2026.10.26',
          'registry_size': 6,
          'hits': <Map<String, dynamic>>[],
          'inventory': <Map<String, dynamic>>[
            <String, dynamic>{'file': 'bridge.py', 'bytes': 1234},
          ],
          'hint': 'If hits empty and ytdlp outdated, run Scorched Earth.',
        });
      }
      return null;
    });
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 600));
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.text('ON-BOARD PYTHON DOCTOR'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('DIAGNOSE'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Frame baseline'), findsOneWidget);
    expect(
      find.textContaining('workbench: 2 frames, 1 jank'),
      findsOneWidget,
    );
    await tester.tap(find.text('RESET FRAME BASELINE'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Frame baseline'), findsOneWidget);
    expect(find.textContaining('No frames recorded yet.'), findsOneWidget);
    expect(
      find.textContaining('workbench: 2 frames, 1 jank'),
      findsNothing,
    );
  });
}
