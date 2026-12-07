// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/widgets/waveform_studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = MethodChannel('com.sovereign.tagger/storage');

  testWidgets('failed peak extraction logs the file path and error instead of failing silently', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('t7r3_waveform_');
    final logs = <String>[];
    final previousPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) logs.add(message);
    };
    addTearDown(() {
      TestDefaultBinaryMessengerBinding
          .instance
          .defaultBinaryMessenger
          .setMockMethodCallHandler(storage, null);
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'getTempDirectory') return tempDir.path;
      return null;
    });

    // No such file on disk and no ffmpeg plugin in the test binding, so
    // _extractPeaks throws and _loadPeaks must log instead of swallowing it.
    const missingPath = '/nonexistent/t7r3-missing-audio.flac';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WaveformStudio(
            filePath: missingPath,
            durationMs: 60000,
            initialIn: Duration.zero,
            initialOut: Duration(seconds: 30),
          ),
        ),
      ),
    );

    // CircularProgressIndicator animates forever, so pump manually (never
    // pumpAndSettle) until the catch logs or the loop budget runs out.
    for (var i = 0; i < 50 && logs.where((l) => l.contains('WaveformStudio')).isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(
      tester.takeException(),
      isNull,
      reason: 'peak extraction failure must stay fail-soft, never leak an error',
    );
    expect(
      logs.any((l) => l.contains('WaveformStudio') && l.contains(missingPath)),
      isTrue,
      reason: 'the catch must log the file path so a silent empty waveform is diagnosable',
    );
    expect(
      logs.any((l) => l.contains('WaveformStudio') && l.contains('failed')),
      isTrue,
      reason: 'the log line must name the failure, not just the path',
    );
    expect(
      find.byType(CircularProgressIndicator),
      findsOneWidget,
      reason: 'the waveform stays empty (still loading) after a failed extraction',
    );

    // Restore inside the body: the test binding asserts every foundation
    // debug variable is unset when the body returns, before tearDowns run.
    debugPrint = previousPrint;
  });
}
