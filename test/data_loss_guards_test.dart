// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/ghost_memory.dart';
import 'package:sovereign_tagger/core/playlists.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _preferences = MethodChannel('plugins.flutter.io/shared_preferences');

SentinelScanProgress _progress({String scanId = 'scan-1'}) {
  return SentinelScanProgress(
    scanId: scanId,
    startedAt: '2026-12-04T00:00:00Z',
    total: 10,
    scanned: 4,
    hits: 1,
    sampled: 0,
    sampleHits: 0,
    pendingUris: const ['content://media/external/audio/media/7'],
  );
}

class _CountingPrefs {
  final values = <String, Object>{};
  final setStringKeys = <String>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void install() {
    SharedPreferences.resetStatic();
    messenger.setMockMethodCallHandler(_preferences, (call) async {
      if (call.method == 'getAll') return Map<String, Object>.from(values);
      final args = call.arguments as Map<Object?, Object?>;
      final rawKey = args['key'] as String;
      final key = rawKey.startsWith('flutter.') ? rawKey.substring('flutter.'.length) : rawKey;
      if (call.method == 'remove') {
        values.remove(key);
        return true;
      }
      if (call.method == 'setString') {
        setStringKeys.add(key);
        values[key] = args['value'] as String;
        return true;
      }
      throw StateError('Unexpected preferences method ${call.method}');
    });
  }

  void uninstall() {
    messenger.setMockMethodCallHandler(_preferences, null);
    SharedPreferences.resetStatic();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = SentinelStore.instance;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory sandbox;

  setUpAll(() {
    final build = Directory('build')..createSync(recursive: true);
    sandbox = build.createTempSync('data_loss_guards_').absolute;
    messenger.setMockMethodCallHandler(_pathProvider, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') return sandbox.path;
      throw StateError('Unexpected path-provider method ${call.method}');
    });
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(_pathProvider, null);
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  setUp(() {
    store.resetForTest();
    PlaylistStore.resetForTest();
    GhostMemory.resetForTest();
    SharedPreferences.resetStatic();
    for (final name in <String>[
      SentinelStore.fileName,
      SentinelStore.progressFileName,
      'sovereign_library.json',
      'sovereign_library.json.corrupt',
    ]) {
      final file = File('${sandbox.path}/$name');
      if (file.existsSync()) file.deleteSync();
    }
  });

  group('D3 SentinelStore load gate', () {
    test('scan-end saves throw and leave a corrupt store file byte-identical', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString('{not json');
      final before = await file.readAsBytes();
      await expectLater(store.ensureLoaded(), throwsFormatException);
      expect(store.saveAtomically, throwsStateError);
      await expectLater(
        store.setScanMetadata('scan-1', '2026-12-04T00:00:00Z'),
        throwsStateError,
      );
      await expectLater(store.saveScanProgress(_progress()), throwsStateError);
      await expectLater(store.clearScanProgress(), throwsStateError);
      expect(await file.readAsBytes(), before);
      expect(await File('${file.path}.part').exists(), isFalse);
    });

    test('a successfully loaded store still saves scan metadata and progress', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString('{"schemaVersion":1,"hits":[]}');
      await store.ensureLoaded();
      await store.setScanMetadata('scan-1', '2026-12-04T00:00:00Z');
      final beforeProgress = await file.readAsString();
      await store.saveScanProgress(_progress());
      expect(await file.readAsString(), beforeProgress);
      final deltaFile = File('${sandbox.path}/${SentinelStore.progressFileName}');
      final delta = jsonDecode(await deltaFile.readAsString()) as Map<String, dynamic>;
      expect(delta['scanId'], 'scan-1');
      expect(delta['scanned'], 4);
      await store.clearScanProgress();
      expect(await deltaFile.exists(), isFalse);
      final cleared = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect(cleared['progress'], isNull);
    });

    test('a missing store file counts as a successful empty load', () async {
      await store.ensureLoaded();
      await store.setScanMetadata('scan-1', '2026-12-04T00:00:00Z');
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      expect(await file.exists(), isTrue);
    });
  });

  group('D4 PlaylistStore corrupt-file quarantine', () {
    test('corrupt library is quarantined and never overwritten', () async {
      final file = File('${sandbox.path}/sovereign_library.json');
      final corrupt = utf8.encode('{not json');
      await file.writeAsBytes(corrupt);
      await PlaylistStore.load();
      expect(PlaylistStore.loadFailed, isTrue);
      expect(PlaylistStore.loadError, isNotNull);
      final quarantine = File('${file.path}.corrupt');
      expect(await quarantine.exists(), isTrue);
      expect(await quarantine.readAsBytes(), corrupt);
      expect(await file.readAsBytes(), corrupt);
      expect(PlaylistStore.playlists.value, isEmpty);
      PlaylistStore.create('Should Not Persist');
      expect(PlaylistStore.playlists.value, hasLength(1));
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(await file.readAsBytes(), corrupt);
      expect(await File('${file.path}.tmp').exists(), isFalse);
      await file.writeAsString(jsonEncode({
        'playlists': [
          {'id': 'p1', 'name': 'Recovered', 'paths': <String>[], 'created': 1},
        ],
        'favorites': <String>[],
        'recent': <String>[],
      }));
      await PlaylistStore.load();
      expect(PlaylistStore.loadFailed, isFalse);
      expect(PlaylistStore.playlists.value.map((p) => p.name), ['Recovered']);
      PlaylistStore.create('After Recovery');
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect((payload['playlists'] as List).length, 2);
    });

    test('a valid library loads and still saves', () async {
      final file = File('${sandbox.path}/sovereign_library.json');
      await file.writeAsString(jsonEncode({
        'playlists': [
          {'id': 'p1', 'name': 'Keep Me', 'paths': ['/music/a.mp3'], 'created': 1},
        ],
        'favorites': ['/music/a.mp3'],
        'recent': <String>[],
      }));
      await PlaylistStore.load();
      expect(PlaylistStore.loadFailed, isFalse);
      expect(PlaylistStore.playlists.value.map((p) => p.name), ['Keep Me']);
      PlaylistStore.create('Second');
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect(
        (payload['playlists'] as List).map((p) => (p as Map<String, dynamic>)['name']),
        containsAll(['Keep Me', 'Second']),
      );
    });

    test('a missing library file loads empty and saves', () async {
      await PlaylistStore.load();
      expect(PlaylistStore.loadFailed, isFalse);
      PlaylistStore.create('First');
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final file = File('${sandbox.path}/sovereign_library.json');
      expect(await file.exists(), isTrue);
    });
  });

  group('D5 GhostMemory single-blob persist', () {
    test('each mutation writes exactly one blob and no legacy keys', () async {
      final prefs = _CountingPrefs();
      prefs.install();
      addTearDown(prefs.uninstall);
      await GhostMemory.ensureLoaded();
      await GhostMemory.recordPlay(
        path: '/music/a.mp3',
        title: 'Test Track 01',
        artist: 'SAMPLE ANCESTOR A',
      );
      await GhostMemory.recordPlay(
        path: '/music/b.mp3',
        title: 'Test Track 02',
        artist: 'SAMPLE ANCESTOR A',
      );
      await GhostMemory.recordSentinelSummary('2026-12-04|2 open');
      expect(prefs.setStringKeys, <String>[
        'ghost_memory_blob_v1',
        'ghost_memory_blob_v1',
        'ghost_memory_blob_v1',
      ]);
      final blob = jsonDecode(prefs.values['ghost_memory_blob_v1'] as String) as Map<String, dynamic>;
      final history = blob['history'] as List;
      final counts = blob['artistCounts'] as Map;
      expect(history.length, 2);
      expect(counts['SAMPLE ANCESTOR A'], 2);
      final derived = <String, int>{};
      for (final record in history) {
        final artist = (record as Map<String, dynamic>)['artist'] as String;
        derived[artist] = (derived[artist] ?? 0) + 1;
      }
      expect(counts, derived);
      expect(blob['lastSentinelSummary'], '2026-12-04|2 open');
      expect(
        prefs.values.keys.where((key) => key.startsWith('ghost_memory_') && key != 'ghost_memory_blob_v1'),
        isEmpty,
      );
    });

    test('a torn legacy trio migrates into one consistent blob', () async {
      SharedPreferences.resetStatic();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'ghost_memory_play_history_v1': jsonEncode([
          {'path': '/music/a.mp3', 'title': 'Test Track 01', 'artist': 'SAMPLE ANCESTOR A', 'playedAtMs': 1},
          {'path': '/music/b.mp3', 'title': 'Test Track 02', 'artist': 'SAMPLE ANCESTOR A', 'playedAtMs': 2},
        ]),
        'ghost_memory_artist_counts_v1': jsonEncode({'SAMPLE ANCESTOR A': 1}),
        'ghost_memory_name_fixes_v1': jsonEncode({}),
      });
      await GhostMemory.ensureLoaded();
      expect(GhostMemory.history, hasLength(2));
      expect(GhostMemory.artistCounts['SAMPLE ANCESTOR A'], 1);
      await GhostMemory.recordPlay(
        path: '/music/c.mp3',
        title: 'Test Track 03',
        artist: 'SAMPLE ANCESTOR A',
      );
      final stored = await SharedPreferences.getInstance();
      final blob = jsonDecode(stored.getString('ghost_memory_blob_v1')!) as Map<String, dynamic>;
      expect((blob['history'] as List).length, GhostMemory.history.length);
      expect(blob['artistCounts'], GhostMemory.artistCounts);
      expect(blob['artistCounts']['SAMPLE ANCESTOR A'], 2);
    });
  });
}
