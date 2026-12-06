// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/doctor_state.dart';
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

  group('DoctorPatchId', () {
    test('covers every patch_id in the Python registry', () {
      final doctorPy = File(
        'android/app/src/main/python/sovereign_yt/doctor.py',
      ).readAsStringSync();
      final registryKeys = RegExp(r'"([a-z0-9_]+)": \{\n\s*"signature"')
          .allMatches(doctorPy)
          .map((m) => m.group(1)!)
          .toList();
      expect(registryKeys, isNotEmpty);
      expect(
        DoctorPatchId.values.map((p) => p.value).toList()..sort(),
        registryKeys..sort(),
      );
    });

    test('fromValue rejects an unknown patch_id', () {
      expect(
        () => DoctorPatchId.fromValue('not_a_real_patch'),
        throwsArgumentError,
      );
    });

    test('label covers every patch id', () {
      for (final patchId in DoctorPatchId.values) {
        expect(patchId.label, isNotEmpty);
      }
    });
  });

  Future<void> pumpSettingsToDoctor(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_diagnose')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Map<String, dynamic> doctorSuccessJson({
    List<Map<String, dynamic>> hits = const [],
  }) {
    return <String, dynamic>{
      'status': 'success',
      'ytdlp_version': '2026.10.26',
      'registry_size': 5,
      'hits': hits,
      'inventory': <Map<String, dynamic>>[
        <String, dynamic>{'file': 'bridge.py', 'bytes': 1234},
      ],
      'hint': 'If hits empty and ytdlp outdated, run Scorched Earth.',
    };
  }

  testWidgets('DIAGNOSE drives Checking then Ready', (tester) async {
    final completer = Completer<String>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'runDoctor') {
        return completer.future;
      }
      return null;
    });

    await pumpSettingsToDoctor(tester);
    expect(find.byKey(const ValueKey('settings_diagnose')), findsOneWidget);
    expect(find.textContaining('Registry 5 rules'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('settings_diagnose')));
    await tester.pump();
    expect(
      find.text('Running on-board python doctor...'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings_diagnose')),
        matching: find.text('DIAGNOSE'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings_diagnose')),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    completer.complete(
      jsonEncode(
        doctorSuccessJson(
          hits: <Map<String, dynamic>>[
            <String, dynamic>{
              'patch_id': 'youtube_403_throttle',
              'file': 'bridge.py download()',
              'hotfix': <String>['add a sleep between extract_info calls'],
            },
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('yt-dlp 2026.10.26'), findsOneWidget);
    expect(find.textContaining('Registry 5 rules'), findsOneWidget);
    expect(find.textContaining('YouTube 403 throttle'), findsOneWidget);
    expect(find.textContaining('bridge.py 1234b'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_diagnose')), findsOneWidget);
  });

  testWidgets('DIAGNOSE shows Failed when the doctor errors', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'runDoctor') {
        return jsonEncode(<String, dynamic>{
          'status': 'error',
          'message': 'boom',
        });
      }
      return null;
    });

    await pumpSettingsToDoctor(tester);
    await tester.tap(find.byKey(const ValueKey('settings_diagnose')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('ERR: boom'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_diagnose')), findsOneWidget);
  });

  testWidgets('DIAGNOSE shows Failed on an unknown registry patch_id',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'runDoctor') {
        return jsonEncode(
          doctorSuccessJson(
            hits: <Map<String, dynamic>>[
              <String, dynamic>{
                'patch_id': 'bogus_patch',
                'file': 'bridge.py',
                'hotfix': <String>['do nothing'],
              },
            ],
          ),
        );
      }
      return null;
    });

    await pumpSettingsToDoctor(tester);
    await tester.tap(find.byKey(const ValueKey('settings_diagnose')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('ERR: Doctor Fault'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_diagnose')), findsOneWidget);
  });

  testWidgets('DIAGNOSE surfaces a persisted boot sweep failure without a log hit',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'secret_store_boot_sweep_failed_keys': <String>['acr_secret'],
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'runDoctor') {
        return jsonEncode(doctorSuccessJson());
      }
      return null;
    });

    await pumpSettingsToDoctor(tester);
    await tester.tap(find.text('DIAGNOSE'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Secret Store boot sweep failed'), findsOneWidget);
    expect(find.textContaining('acr_secret'), findsOneWidget);
    expect(find.text('DIAGNOSE'), findsOneWidget);
  });
}
