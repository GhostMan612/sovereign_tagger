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
import 'package:sovereign_tagger/core/playlists.dart';
import 'package:sovereign_tagger/screens/photos_screen.dart';
import 'package:sovereign_tagger/screens/settings_screen.dart';
import 'package:sovereign_tagger/tabs/tab_library.dart';
import 'package:sovereign_tagger/widgets/pcm_wave_painter.dart';

Future<void> flushAsync(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const permissions =
      MethodChannel('flutter.baseflow.com/permissions/methods');
  const ytdlp = MethodChannel('com.sovereign.tagger/ytdlp');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FrameTelemetry.instance.reset();
    PlaylistStore.resetForTest();
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(storage, null);
    messenger.setMockMethodCallHandler(permissions, null);
    messenger.setMockMethodCallHandler(ytdlp, null);
    messenger.setMockMethodCallHandler(pathProvider, null);
    FrameTelemetry.instance.reset();
    PlaylistStore.resetForTest();
  });

  testWidgets('golden: workbench wave view', (tester) async {
    final bars = ValueNotifier<List<double>>(<double>[
      0.2, 0.9, 0.5, 0.7, 0.3, 1.0, 0.4, 0.6, 0.8, 0.15, 0.55, 0.95,
      0.25, 0.65, 0.45, 0.85, 0.35, 0.75, 0.1, 0.5, 0.9, 0.3, 0.6, 0.2,
      0.8, 0.4, 0.7, 0.5, 0.95, 0.15, 0.65, 0.35, 0.85, 0.25, 0.55, 0.75,
      0.45, 0.9, 0.1, 0.6, 0.3, 0.8, 0.5, 0.7, 0.2, 0.95, 0.4, 0.65,
    ]);
    addTearDown(bars.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: SizedBox(
              key: const Key('pcmWaveGolden'),
              width: 400,
              height: 88,
              child: CustomPaint(painter: PcmWavePainter(bars)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byKey(const Key('pcmWaveGolden')),
      matchesGoldenFile('goldens/pcm_wave_view.png'),
    );
  });

  testWidgets('golden: photos grid tile', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      return null;
    });
    messenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'sdkInt') return 33;
      if (call.method == 'queryPhotos') {
        return <Map<String, Object?>>[
          <String, Object?>{
            'id': 1,
            'uri': 'content://media/1',
            'path': '/photos/a.jpg',
            'displayName': 'a.jpg',
            'mime': 'image/jpeg',
            'size': 1000,
            'dateAdded': 1700000000,
            'width': 4000,
            'height': 3000,
          },
          <String, Object?>{
            'id': 2,
            'uri': 'content://media/2',
            'path': '/photos/b.jpg',
            'displayName': 'b.jpg',
            'mime': 'image/jpeg',
            'size': 2000,
            'dateAdded': 1700000001,
            'width': 3000,
            'height': 4000,
          },
        ];
      }
      if (call.method == 'loadPhotoThumbnail') return null;
      return null;
    });
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 600));
    await tester.pumpWidget(const MaterialApp(home: PhotosScreen()));
    await tester.pump();
    await flushAsync(tester);
    await tester.pump();
    expect(find.text('2 photos'), findsOneWidget);
    expect(find.byIcon(Icons.image_outlined), findsNWidgets(2));
    await expectLater(
      find.byType(PhotosScreen),
      matchesGoldenFile('goldens/photos_grid.png'),
    );
  });

  testWidgets('golden: library row', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      return null;
    });
    messenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'sdkInt') return 33;
      if (call.method == 'queryAudio') {
        return <Map<String, Object?>>[
          <String, Object?>{
            'uri': 'content://media/1',
            'path': '/music/SAMPLE ANCESTOR A.mp3',
            'title': 'SAMPLE ANCESTOR A',
            'artist': 'SAMPLE ARTIST',
            'album': 'SAMPLE ALBUM',
            'albumArtist': 'SAMPLE ARTIST',
            'albumId': 1,
            'durationMs': 183000,
            'track': 1,
            'disc': 1,
            'year': 2024,
            'dateAdded': 1700000000,
            'displayName': 'SAMPLE ANCESTOR A.mp3',
          },
          <String, Object?>{
            'uri': 'content://media/2',
            'path': '/music/SAMPLE ANCESTOR B.flac',
            'title': 'SAMPLE ANCESTOR B',
            'artist': 'SAMPLE ARTIST',
            'album': 'SAMPLE ALBUM',
            'albumArtist': 'SAMPLE ARTIST',
            'albumId': 1,
            'durationMs': 241000,
            'track': 2,
            'disc': 1,
            'year': 2024,
            'dateAdded': 1700000001,
            'displayName': 'SAMPLE ANCESTOR B.flac',
          },
        ];
      }
      if (call.method == 'loadArtwork') return null;
      return null;
    });
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 600));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TabLibrary())),
    );
    await tester.pump();
    await flushAsync(tester);
    await tester.tap(find.text('SCAN MUSIC LIBRARY'));
    await tester.pump();
    await flushAsync(tester);
    await tester.pump();
    expect(find.text('SAMPLE ANCESTOR A'), findsOneWidget);
    expect(find.text('SAMPLE ANCESTOR B'), findsOneWidget);
    await expectLater(
      find.byType(TabLibrary),
      matchesGoldenFile('goldens/library_row.png'),
    );
  });

  testWidgets('golden: doctor screen', (tester) async {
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
    messenger.setMockMethodCallHandler(ytdlp, (call) async {
      if (call.method == 'runDoctor') {
        return jsonEncode(<String, dynamic>{
          'status': 'success',
          'ytdlp_version': '2026.10.26',
          'registry_size': 6,
          'hits': <Map<String, dynamic>>[
            <String, dynamic>{
              'patch_id': 'youtube_403_throttle',
              'field': 'yt-dlp throttling',
              'file': 'bridge.py download()',
              'hotfix': <String>['add a sleep between extract_info calls'],
            },
          ],
          'inventory': <Map<String, dynamic>>[
            <String, dynamic>{'file': 'bridge.py', 'bytes': 1234},
          ],
          'hint': 'If hits empty and ytdlp outdated, run Scorched Earth.',
        });
      }
      return null;
    });
    final sandbox = Directory.systemTemp.createTempSync('t4a_doctor_');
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
    expect(find.textContaining('Registry 6 rules'), findsOneWidget);
    expect(find.textContaining('Frame baseline'), findsOneWidget);
    expect(
      find.textContaining('workbench: 2 frames, 1 jank'),
      findsOneWidget,
    );
    await expectLater(
      find.textContaining('Registry 6 rules'),
      matchesGoldenFile('goldens/doctor_screen.png'),
    );
  });
}
