// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/screens/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.sovereign.tagger/ytdlp');

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('Settings shows the Whisper download entry when the model is absent', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getUpdaterStatus') {
        return jsonEncode(<String, dynamic>{
          'status': 'success',
          'bundled_version': '2026.10.26',
          'active_version': '2026.11.14',
          'active_source': 'overlay',
          'pending_version': null,
          'restart_required': false,
          'recovery_required': false,
        });
      }
      return null;
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.text('DOWNLOAD WHISPER (~141 MB)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('> WHISPER OFFLINE FALLBACK [141 MB]'), findsOneWidget);
    expect(find.text('DOWNLOAD WHISPER (~141 MB)'), findsOneWidget);
    expect(find.text('NOT INSTALLED'), findsOneWidget);
  });
}
