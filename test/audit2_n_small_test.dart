// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/embedding_service.dart';
import 'package:sovereign_tagger/core/ghost_memory.dart';
import 'package:sovereign_tagger/core/playlists.dart';
import 'package:sovereign_tagger/core/sentinel_scanner.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';
import 'package:sovereign_tagger/services/rrf_fusion.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _embedChannel = MethodChannel('test/audit2-n/embeddings');
const _id3 = MethodChannel('com.sovereign.tagger/id3');

SentinelHit _hit(String id, {String severity = 'medium'}) {
  return SentinelHit(
    id: id,
    uri: 'content://media/external/audio/media/$id',
    path: '/music/a.mp3',
    size: 1024,
    dateAdded: 1700000000,
    displayName: 'Track $id.mp3',
    expectedName: '01 - Sample Artist · Track $id.mp3',
    issues: const ['MISSING_TITLE'],
    severity: severity,
    tagSnapshot: SentinelTagSnapshot(title: 'Track $id', artist: 'Sample Artist'),
    firstSeen: '2026-12-04T00:00:00Z',
    lastSeen: '2026-12-04T00:00:00Z',
    scanId: 'scan-1',
  );
}

Map<String, dynamic> _hitJson(String id, {Object? size = 1024, Object? severity = 'medium'}) {
  return <String, dynamic>{
    'id': id,
    'uri': 'content://media/external/audio/media/$id',
    'path': '/music/a.mp3',
    'size': size,
    'dateAdded': 1700000000,
    'displayName': 'Track $id.mp3',
    'expectedName': '01 - Sample Artist · Track $id.mp3',
    'issues': ['MISSING_TITLE'],
    'severity': severity,
    'tagSnapshot': {'TITLE': 'Track $id', 'ARTIST': 'Sample Artist'},
    'evidence': {},
    'status': 'open',
    'statusReason': '',
    'firstSeen': '2026-12-04T00:00:00Z',
    'lastSeen': '2026-12-04T00:00:00Z',
    'scanId': 'scan-1',
  };
}

Uint8List _vectorBin({int count = 1, int truncateAt = -1, int trailing = 0}) {
  const dims = 256;
  final pathBytes = utf8.encode('/sample/reference-1.flac');
  final snipBytes = utf8.encode('sample');
  final recordLen = 2 + pathBytes.length + 2 + snipBytes.length + 12 + dims * 4;
  final total = 20 + count * recordLen + trailing;
  final bytes = Uint8List(total);
  final bd = ByteData.sublistView(bytes);
  bd.setUint32(0, 0x47564543, Endian.little);
  bd.setUint32(4, 1, Endian.little);
  bd.setUint32(8, EmbeddingGemmaService.fallbackEngineId, Endian.little);
  bd.setUint32(12, dims, Endian.little);
  bd.setUint32(16, count, Endian.little);
  var offset = 20;
  for (var i = 0; i < count; i++) {
    bd.setUint16(offset, pathBytes.length, Endian.little);
    offset += 2;
    bytes.setRange(offset, offset + pathBytes.length, pathBytes);
    offset += pathBytes.length;
    bd.setUint16(offset, snipBytes.length, Endian.little);
    offset += 2;
    bytes.setRange(offset, offset + snipBytes.length, snipBytes);
    offset += snipBytes.length;
    bd.setInt64(offset, 123456789, Endian.little);
    offset += 8;
    bd.setUint32(offset, 42, Endian.little);
    offset += 4;
    for (var d = 0; d < dims; d++) {
      bd.setFloat32(offset, d == 0 ? 1.0 : 0.0, Endian.little);
      offset += 4;
    }
  }
  if (truncateAt >= 0) return bytes.sublist(0, truncateAt);
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = SentinelStore.instance;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory sandbox;

  setUpAll(() {
    final build = Directory('build')..createSync(recursive: true);
    sandbox = build.createTempSync('audit2_n_small_').absolute;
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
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

  group('D7 RRF fusion', () {
    test('score matches 1/(60+r_fts) + 1/(60+r_vec)', () {
      expect(RrfFusion.score(ftsRank: 1, vecRank: 1), 2 / 61);
      expect(RrfFusion.score(ftsRank: 9, vecRank: 19), 1 / 69 + 1 / 79);
    });

    test('an entry ranked in both lists beats entries ranked in only one', () {
      final fused = RrfFusion.fuse(
        {'a': 5.0, 'x': 1.0},
        {'b': 0.9, 'x': 0.1},
      );
      expect(fused.first.key, 'x');
      expect(fused.first.value, 1 / 62 + 1 / 62);
    });

    test('a missing side contributes zero', () {
      final fused = RrfFusion.fuse({'a': 5.0}, {'b': 0.9});
      expect(fused.map((e) => e.key), containsAll(['a', 'b']));
      expect(fused.first.value, 1 / 61);
    });

    test('kbMinRrfScore admits a top hit and rejects a bottom hit', () {
      expect(RrfFusion.score(ftsRank: 1, vecRank: 1), greaterThan(GhostBrain.kbMinRrfScore));
      expect(RrfFusion.score(ftsRank: 100, vecRank: 100), lessThan(GhostBrain.kbMinRrfScore));
    });
  });

  group('D8 named thresholds', () {
    test('each path has its own named floor and the proposal split is explicit', () {
      expect(SentinelGhostProposals.minScore, 0.35);
      expect(SentinelGhostProposals.maxProposals, 3);
      expect(SentinelGhostProposals.topK, 5);
      expect(GhostBrain.semanticPlayNativeFloor, 0.28);
      expect(GhostBrain.semanticPlayFallbackFloor, 0.16);
      expect(GhostBrain.semanticPlayStrictNativeFloor, 0.46);
      expect(GhostBrain.semanticPlayStrictFallbackFloor, 0.30);
      expect(GhostBrain.semanticPlayChoiceMargin, 0.08);
      expect(GhostBrain.semanticPlayTopK, 5);
      expect(GhostBrain.semanticPlayChoiceCount, 3);
    });
  });

  group('D2 migrations', () {
    test('sentinel payload migrates a versionless file to v1', () {
      final migrated = SentinelStore.migratePayload(<String, dynamic>{'hits': []});
      expect(migrated['schemaVersion'], 1);
      expect(
        SentinelStore.migratePayload(<String, dynamic>{'schemaVersion': 1, 'hits': []})['schemaVersion'],
        1,
      );
    });

    test('sentinel payload rejects a future schema and a non-integer version', () {
      expect(
        () => SentinelStore.migratePayload(<String, dynamic>{'schemaVersion': 2}),
        throwsFormatException,
      );
      expect(
        () => SentinelStore.migratePayload(<String, dynamic>{'schemaVersion': '1'}),
        throwsFormatException,
      );
    });

    test('a versionless sentinel file loads and the next save stamps v1', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString(jsonEncode({'hits': [_hitJson('h1')]}));
      await store.ensureLoaded();
      expect(store.allHits.map((h) => h.id), ['h1']);
      await store.saveAtomically();
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect(payload['schemaVersion'], 1);
    });

    test('a future-schema sentinel file fails loudly and refuses writes', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString(jsonEncode({'schemaVersion': 2, 'hits': []}));
      await expectLater(store.ensureLoaded(), throwsFormatException);
      expect(store.saveAtomically, throwsStateError);
    });

    test('ghost memory blob migrates a versionless blob to v1', () {
      final migrated = GhostMemory.migrateBlob(<String, dynamic>{'history': []});
      expect(migrated['schemaVersion'], 1);
      expect(
        () => GhostMemory.migrateBlob(<String, dynamic>{'schemaVersion': 99}),
        throwsFormatException,
      );
    });

    test('a versionless ghost memory blob loads and the next persist stamps v1', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ghost_memory_blob_v1', jsonEncode({
        'history': [
          {'path': '/music/a.mp3', 'title': 'Test Track 01', 'artist': 'SAMPLE ANCESTOR A', 'playedAtMs': 1},
        ],
        'artistCounts': {'SAMPLE ANCESTOR A': 1},
        'nameFixes': {},
        'lastSentinelSummary': '',
      }));
      await GhostMemory.ensureLoaded();
      expect(GhostMemory.history, hasLength(1));
      await GhostMemory.recordSentinelSummary('2026-12-04|1 open');
      final blob = jsonDecode(prefs.getString('ghost_memory_blob_v1')!) as Map<String, dynamic>;
      expect(blob['schemaVersion'], 1);
    });

    test('a future-schema ghost memory blob fails loudly', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'ghost_memory_blob_v1',
        jsonEncode({'schemaVersion': 99, 'history': []}),
      );
      await expectLater(GhostMemory.ensureLoaded(), throwsFormatException);
    });
  });

  group('D11 strict parsing', () {
    test('sentinel hit rejects wrong-typed fields instead of coercing', () {
      expect(() => SentinelHit.fromJson(_hitJson('h1', size: 'big')), throwsFormatException);
      expect(() => SentinelHit.fromJson(_hitJson('h1', severity: 3)), throwsFormatException);
      expect(
        () => SentinelHit.fromJson(<String, dynamic>{..._hitJson('h1'), 'issues': 'MISSING_TITLE'}),
        throwsFormatException,
      );
      expect(
        () => SentinelHit.fromJson(<String, dynamic>{..._hitJson('h1'), 'issues': [7]}),
        throwsFormatException,
      );
      final hit = SentinelHit.fromJson(_hitJson('h1'));
      expect(hit.size, 1024);
      expect(hit.severity, 'medium');
    });

    test('ghost play record rejects a wrong-typed playedAtMs', () {
      expect(
        () => GhostPlayRecord.fromJson(<String, dynamic>{
          'path': '/music/a.mp3',
          'title': 'Test Track 01',
          'artist': 'SAMPLE ANCESTOR A',
          'playedAtMs': 'soon',
        }),
        throwsFormatException,
      );
    });

    test('a bad-typed hit fails the load loudly and writes stay refused', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString(
        jsonEncode({'schemaVersion': 1, 'hits': [_hitJson('h1', size: 'big')]}),
      );
      await expectLater(store.ensureLoaded(), throwsFormatException);
      expect(store.saveAtomically, throwsStateError);
      expect(await file.readAsString(), contains('"big"'));
    });
  });

  group('D9 map lookups', () {
    test('upsertAll replaces by id without duplicating', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString(
        jsonEncode({'schemaVersion': 1, 'hits': [_hitJson('h1'), _hitJson('h2')]}),
      );
      await store.ensureLoaded();
      expect(store.allHits, hasLength(2));
      await store.upsertAll([_hit('h1', severity: 'high'), _hit('h3')]);
      expect(store.allHits, hasLength(3));
      expect(store.byId('h1')?.severity, 'high');
      expect(store.byId('h3'), isNotNull);
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect((payload['hits'] as List).length, 3);
    });
  });

  group('D12 delta progress and immediate flush', () {
    test('scan progress ticks write the delta file, not the whole store', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString(jsonEncode({'schemaVersion': 1, 'hits': [_hitJson('h1')]}));
      await store.ensureLoaded();
      await store.setScanMetadata('scan-1', '2026-12-04T00:00:00Z');
      final snapshotBefore = await file.readAsString();
      await store.saveScanProgress(SentinelScanProgress(
        scanId: 'scan-1',
        startedAt: '2026-12-04T00:00:00Z',
        total: 10,
        scanned: 4,
        hits: 1,
        sampled: 0,
        sampleHits: 0,
        pendingUris: const [],
      ));
      expect(await file.readAsString(), snapshotBefore);
      final deltaFile = File('${sandbox.path}/${SentinelStore.progressFileName}');
      final delta = jsonDecode(await deltaFile.readAsString()) as Map<String, dynamic>;
      expect(delta['scanned'], 4);
      await store.saveScanProgress(SentinelScanProgress(
        scanId: 'scan-1',
        startedAt: '2026-12-04T00:00:00Z',
        total: 10,
        scanned: 9,
        hits: 1,
        sampled: 0,
        sampleHits: 0,
        pendingUris: const [],
      ));
      expect(await file.readAsString(), snapshotBefore);
      final delta2 = jsonDecode(await deltaFile.readAsString()) as Map<String, dynamic>;
      expect(delta2['scanned'], 9);
      store.resetForTest();
      await store.ensureLoaded();
      expect(store.scanProgress?.scanned, 9);
      await store.clearScanProgress();
      expect(await deltaFile.exists(), isFalse);
    });

    test('flushNow persists playlists immediately without the debounce', () async {
      await PlaylistStore.load();
      PlaylistStore.create('Road Trip');
      await PlaylistStore.flushNow();
      final file = File('${sandbox.path}/sovereign_library.json');
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect((payload['playlists'] as List).length, 1);
    });

    test('flushNow refuses to write over a corrupt library', () async {
      final file = File('${sandbox.path}/sovereign_library.json');
      final corrupt = utf8.encode('{not json');
      await file.writeAsBytes(corrupt);
      await PlaylistStore.load();
      expect(PlaylistStore.loadFailed, isTrue);
      PlaylistStore.create('Should Not Persist');
      await PlaylistStore.flushNow();
      expect(await file.readAsBytes(), corrupt);
      expect(await File('${file.path}.tmp').exists(), isFalse);
    });
  });

  group('D10 vector index integrity', () {
    late Directory root;
    late EmbeddingGemmaService embedder;
    late GhostVectorIndex index;
    final vector = List<double>.generate(256, (i) => i == 0 ? 1.0 : 0.0);

    setUp(() async {
      root = await Directory.systemTemp.createTemp('audit2_n_vectors_');
      embedder = EmbeddingGemmaService.forTesting(
        channel: _embedChannel,
        prepareAssets: () async {},
      );
      index = GhostVectorIndex.scoped(
        embedder: embedder,
        indexFile: () async => File('${root.path}/vectors.bin'),
      );
      messenger.setMockMethodCallHandler(_embedChannel, (call) async {
        switch (call.method) {
          case 'isAvailable':
            return false;
          case 'status':
            return {'filesReady': false, 'loaded': false};
          case 'embedText':
            return vector;
          case 'embedBatch':
            final args = call.arguments as Map<Object?, Object?>;
            return [for (final _ in args['texts'] as List<Object?>) vector];
          case 'unloadModel':
            return true;
          default:
            throw StateError('Unexpected native call: ${call.method}');
        }
      });
      messenger.setMockMethodCallHandler(_id3, (call) async => <String, String>{});
    });

    tearDown(() async {
      messenger.setMockMethodCallHandler(_embedChannel, null);
      messenger.setMockMethodCallHandler(_id3, null);
      index.state.dispose();
      embedder.nativeActiveNotifier.dispose();
      await root.delete(recursive: true);
    });

    test('validateIndexBytes accepts a well-formed file', () {
      GhostVectorIndex.validateIndexBytes(_vectorBin(count: 2));
    });

    test('validateIndexBytes rejects truncation and trailing bytes', () {
      final valid = _vectorBin(count: 1);
      expect(
        () => GhostVectorIndex.validateIndexBytes(valid.sublist(0, 10)),
        throwsFormatException,
      );
      expect(
        () => GhostVectorIndex.validateIndexBytes(valid.sublist(0, valid.length - 10)),
        throwsFormatException,
      );
      expect(
        () => GhostVectorIndex.validateIndexBytes(_vectorBin(count: 1, trailing: 3)),
        throwsFormatException,
      );
    });

    test('a truncated index fails loudly and never reports warm', () async {
      final file = File('${root.path}/vectors.bin');
      await file.writeAsBytes(_vectorBin(count: 1, truncateAt: 100));
      await expectLater(index.loadFromDiskIfNeeded(), throwsFormatException);
      expect(index.isWarm, isFalse);
    });

    test('a truncated index is quarantined and rebuilt on ensureIndexed', () async {
      final file = File('${root.path}/vectors.bin');
      await file.writeAsBytes(_vectorBin(count: 1, truncateAt: 100));
      final track = GhostTrack(
        path: '/sample/reference-1.flac',
        title: 'Sample Song',
        artist: 'Sample Artist',
        album: 'Sample Album',
      );
      final count = await index.ensureIndexed([track], readEmbeddedLyrics: false);
      expect(count, 1);
      expect(await File('${root.path}/vectors.bin.corrupt').exists(), isTrue);
      final reloaded = GhostVectorIndex.scoped(
        embedder: embedder,
        indexFile: () async => File('${root.path}/vectors.bin'),
      );
      addTearDown(reloaded.state.dispose);
      await reloaded.loadFromDiskIfNeeded();
      expect(reloaded.state.value.indexedCount, 1);
    });

    test('vector index bytes export and import round-trip', () async {
      final file = File('${root.path}/vectors.bin');
      await file.writeAsBytes(_vectorBin(count: 1));
      await index.loadFromDiskIfNeeded();
      expect(index.state.value.indexedCount, 1);
      final exported = await index.exportIndexBytes();
      expect(exported, isNotNull);
      final target = GhostVectorIndex.scoped(
        embedder: embedder,
        indexFile: () async => File('${root.path}/restored.bin'),
      );
      addTearDown(target.state.dispose);
      await target.importIndexBytes(exported!);
      expect(target.state.value.indexedCount, 1);
      expect(await File('${root.path}/restored.bin').exists(), isTrue);
    });

    test('golden vectors.bin fixture validates and loads with both records', () async {
      final bytes = await File('test/resources/vectors.bin').readAsBytes();
      GhostVectorIndex.validateIndexBytes(bytes);
      final file = File('${root.path}/vectors.bin');
      await file.writeAsBytes(bytes);
      await index.loadFromDiskIfNeeded();
      expect(index.state.value.indexedCount, 2);
      final exported = await index.exportIndexBytes();
      expect(exported, isNotNull);
      GhostVectorIndex.validateIndexBytes(exported!);
    });
  });

  group('D6 store round-trips', () {
    test('sentinel snapshot exports and restores', () async {
      final file = File('${sandbox.path}/${SentinelStore.fileName}');
      await file.writeAsString(
        jsonEncode({'schemaVersion': 1, 'hits': [_hitJson('h1'), _hitJson('h2')]}),
      );
      await store.ensureLoaded();
      final exported = store.exportHitsJson(store.allHits);
      store.resetForTest();
      await file.delete();
      await store.restoreSnapshotJson(exported);
      expect(store.allHits.map((h) => h.id), ['h1', 'h2']);
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect(payload['schemaVersion'], 1);
      expect((payload['hits'] as List).length, 2);
    });

    test('ghost memory blob exports and restores', () async {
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
      final exported = await GhostMemory.exportBlob();
      expect(exported, isNotNull);
      await GhostMemory.forgetAll();
      expect(GhostMemory.history, isEmpty);
      await GhostMemory.importBlob(exported!);
      expect(GhostMemory.history, hasLength(2));
      expect(GhostMemory.artistCounts['SAMPLE ANCESTOR A'], 2);
    });

    test('playlist library exports and restores', () async {
      await PlaylistStore.load();
      final created = PlaylistStore.create('Road Trip', ['/music/a.mp3']);
      PlaylistStore.toggleFavorite('/music/a.mp3');
      final exported = PlaylistStore.exportLibraryJson();
      PlaylistStore.resetForTest();
      final file = File('${sandbox.path}/sovereign_library.json');
      if (await file.exists()) await file.delete();
      await PlaylistStore.importLibraryJson(exported);
      expect(PlaylistStore.playlists.value.map((p) => p.name), ['Road Trip']);
      expect(PlaylistStore.playlists.value.first.paths, ['/music/a.mp3']);
      expect(PlaylistStore.isFavorite('/music/a.mp3'), isTrue);
      expect(created.id, PlaylistStore.playlists.value.first.id);
      final payload = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      expect((payload['playlists'] as List).length, 1);
    });
  });
}
