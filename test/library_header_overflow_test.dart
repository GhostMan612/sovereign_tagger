// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';
import 'package:sovereign_tagger/tabs/tab_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  late Completer<List<Map<String, Object?>>> audioGate;

  setUp(() {
    audioGate = Completer<List<Map<String, Object?>>>();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      if (call.method == 'requestPermissions') {
        final requested = (call.arguments as List).cast<int>();
        return {for (final value in requested) value: 1};
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, (call) async {
      switch (call.method) {
        case 'sdkInt':
          return 34;
        case 'queryAudio':
          return audioGate.future;
        case 'loadArtwork':
          return null;
      }
      return null;
    });
    SovereignState.currentTab.value = 4;
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissions, null);
    SovereignState.currentTab.value = 0;
  });

  testWidgets('header does not overflow with the loading status at a large font scale', (tester) async {
    tester.view.physicalSize = const Size(720, 1604);
    tester.view.devicePixelRatio = 1.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const Scaffold(body: TabLibrary()),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Scanning Music Library...'), findsOneWidget);
    expect(tester.takeException(), isNull);
    audioGate.complete(<Map<String, Object?>>[
      {
        'uri': 'content://media/external/audio/media/1',
        'path': '/storage/emulated/0/Music/SAMPLE ANCESTOR A.mp3',
        'displayName': 'SAMPLE ANCESTOR A.mp3',
        'title': 'SAMPLE ANCESTOR A',
        'artist': 'SAMPLE',
        'album': 'SAMPLE ALBUM',
        'durationMs': 1000,
      },
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });
}
