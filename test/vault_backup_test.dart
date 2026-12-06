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
import 'package:sovereign_tagger/core/vault_backup.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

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

Uint8List _vectorBin({int count = 1}) {
  const dims = 256;
  final snipBytes = utf8.encode('sample');
  final recordLen =
      2 + '/sample/reference-1.flac'.length + 2 + snipBytes.length + 12 + dims * 4;
  final total = 20 + count * recordLen;
  final bytes = Uint8List(total);
  final bd = ByteData.sublistView(bytes);
  bd.setUint32(0, 0x47564543, Endian.little);
  bd.setUint32(4, 1, Endian.little);
  bd.setUint32(8, EmbeddingGemmaService.fallbackEngineId, Endian.little);
  bd.setUint32(12, dims, Endian.little);
  bd.setUint32(16, count, Endian.little);
  var offset = 20;
  for (var i = 0; i < count; i++) {
    final pathBytes = utf8.encode('/sample/reference-${i + 1}.flac');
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
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = SentinelStore.instance;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory sandbox;
  late Directory supportDir;

  File vectorFile() =>
      File('${supportDir.path}/embedding_gemma/ghost_vectors.bin');

  Future<void> seedAllFour() async {
    await store.upsertAll([_hit('h1'), _hit('h2')]);
    final file = vectorFile();
    await file.parent.create(recursive: true);
    await file.writeAsBytes(_vectorBin(count: 2));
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
    await PlaylistStore.load();
    PlaylistStore.create('Road Trip', ['/music/a.mp3']);
    PlaylistStore.toggleFavorite('/music/a.mp3');
  }

  Future<void> wipeAllFour() async {
    store.resetForTest();
    final sentinelFile = File('${sandbox.path}/${SentinelStore.fileName}');
    if (await sentinelFile.exists()) await sentinelFile.delete();
    final progressFile =
        File('${sandbox.path}/${SentinelStore.progressFileName}');
    if (await progressFile.exists()) await progressFile.delete();
    final vectors = vectorFile();
    if (await vectors.exists()) await vectors.delete();
    await GhostMemory.forgetAll();
    PlaylistStore.resetForTest();
    final libraryFile = File('${sandbox.path}/sovereign_library.json');
    if (await libraryFile.exists()) await libraryFile.delete();
    final corruptFile = File('${sandbox.path}/sovereign_library.json.corrupt');
    if (await corruptFile.exists()) await corruptFile.delete();
  }

  setUpAll(() {
    final build = Directory('build')..createSync(recursive: true);
    sandbox = build.createTempSync('vault_backup_').absolute;
    supportDir = Directory('${sandbox.path}/support')..createSync(recursive: true);
    messenger.setMockMethodCallHandler(_pathProvider, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return sandbox.path;
      }
      if (call.method == 'getApplicationSupportDirectory') {
        return supportDir.path;
      }
      throw StateError('Unexpected path-provider method ${call.method}');
    });
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(_pathProvider, null);
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  setUp(() async {
    store.resetForTest();
    PlaylistStore.resetForTest();
    GhostMemory.resetForTest();
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await wipeAllFour();
  });

  group('Q1 vault backup assembler', () {
    test('seeded stores build a payload with all four keys non-empty', () async {
      await seedAllFour();
      final payload = await buildVaultBackupPayload();
      expect(
        payload.keys.toSet(),
        containsAll(<String>[
          vaultBackupSentinelKey,
          vaultBackupVectorsKey,
          vaultBackupMemoryKey,
          vaultBackupLibraryKey,
        ]),
      );
      for (final key in <String>[
        vaultBackupSentinelKey,
        vaultBackupVectorsKey,
        vaultBackupMemoryKey,
        vaultBackupLibraryKey,
      ]) {
        final value = payload[key];
        expect(value, isA<String>());
        expect((value as String).isNotEmpty, isTrue);
      }
      final sentinel = jsonDecode(payload[vaultBackupSentinelKey] as String)
          as Map<String, dynamic>;
      expect(
        (sentinel['hits'] as List)
            .map((h) => (h as Map<String, dynamic>)['id']),
        ['h1', 'h2'],
      );
      final vectorBytes =
          base64Decode(payload[vaultBackupVectorsKey] as String);
      GhostVectorIndex.validateIndexBytes(vectorBytes);
      expect(
        ByteData.sublistView(vectorBytes).getUint32(16, Endian.little),
        2,
      );
      final memory = jsonDecode(payload[vaultBackupMemoryKey] as String)
          as Map<String, dynamic>;
      expect((memory['history'] as List).length, 2);
      final library = jsonDecode(payload[vaultBackupLibraryKey] as String)
          as Map<String, dynamic>;
      expect(
        (library['playlists'] as List).map(
          (p) => (p as Map<String, dynamic>)['name'],
        ),
        ['Road Trip'],
      );
      expect(library['favorites'], contains('/music/a.mp3'));
    });

    test('wipe then restore round-trips all four stores', () async {
      await seedAllFour();
      final payload = await buildVaultBackupPayload();
      await wipeAllFour();
      await store.ensureLoaded();
      expect(store.allHits, isEmpty);
      expect(await GhostVectorIndex.instance.exportIndexBytes(), isNull);
      expect(GhostMemory.history, isEmpty);
      await PlaylistStore.load();
      expect(PlaylistStore.playlists.value, isEmpty);
      final result = await restoreVaultBackupPayload(payload);
      expect(result.failed, isEmpty);
      expect(
        result.restored,
        <String>[
          'Sentinel index',
          'Vector index',
          'Play history',
          'Playlists',
        ],
      );
      expect(store.allHits.map((h) => h.id), ['h1', 'h2']);
      expect(GhostVectorIndex.instance.state.value.indexedCount, 2);
      expect(
        GhostMemory.history.map((r) => r.path),
        containsAll(<String>['/music/a.mp3', '/music/b.mp3']),
      );
      expect(GhostMemory.history, hasLength(2));
      expect(GhostMemory.artistCounts['SAMPLE ANCESTOR A'], 2);
      expect(
        PlaylistStore.playlists.value.map((p) => p.name),
        ['Road Trip'],
      );
      expect(PlaylistStore.playlists.value.first.paths, ['/music/a.mp3']);
      expect(PlaylistStore.isFavorite('/music/a.mp3'), isTrue);
    });

    test('a failing store export fails the whole backup, no partial payload',
        () async {
      await seedAllFour();
      final stores = VaultBackupStores.defaults().copyWith(
        exportMemory: () async =>
            throw const FileSystemException('simulated export failure'),
      );
      await expectLater(
        buildVaultBackupPayload(stores: stores),
        throwsA(
          isA<VaultBackupFailure>()
              .having((e) => e.store, 'store', 'Play history')
              .having(
                (e) => e.toString(),
                'message',
                contains('Play history'),
              ),
        ),
      );
    });

    test('a corrupt playlist library file fails the backup as Playlists',
        () async {
      final libraryFile = File('${sandbox.path}/sovereign_library.json');
      await libraryFile.writeAsString('{not json');
      await expectLater(
        buildVaultBackupPayload(),
        throwsA(
          isA<VaultBackupFailure>()
              .having((e) => e.store, 'store', 'Playlists'),
        ),
      );
    });

    test('restore is best-effort: one bad store fails while the rest restore',
        () async {
      await seedAllFour();
      final payload = await buildVaultBackupPayload();
      payload[vaultBackupVectorsKey] = 'not-base64!!!';
      await wipeAllFour();
      final result = await restoreVaultBackupPayload(payload);
      expect(
        result.restored,
        <String>['Sentinel index', 'Play history', 'Playlists'],
      );
      expect(result.failed, hasLength(1));
      expect(result.failed.first, startsWith('Vector index:'));
      expect(store.allHits.map((h) => h.id), ['h1', 'h2']);
      expect(GhostMemory.history, hasLength(2));
      expect(
        PlaylistStore.playlists.value.map((p) => p.name),
        ['Road Trip'],
      );
    });
  });

  group('T2D golden archive fixtures', () {
    Future<Map<String, dynamic>> loadFixture(String name) async {
      final text =
          await File('test/fixtures/$name').readAsString();
      return jsonDecode(text) as Map<String, dynamic>;
    }

    test('fixtures are under the 50 KB cap', () async {
      for (final name in <String>[
        'golden_backup_v1.json',
        'golden_backup_v2.json',
        'golden_backup_v2.sov2',
      ]) {
        final size = await File('test/fixtures/$name').length();
        expect(size, lessThan(50 * 1024), reason: name);
      }
    });

    test('golden v1 fixture is a legacy envelope with no vault stores',
        () async {
      final fixture = await loadFixture('golden_backup_v1.json');
      expect(fixture['version'], 1);
      expect(fixture['settings'], isA<Map>());
      expect(fixture['eq_presets'], isA<Map>());
      expect(fixture['playlists'], isA<Map>());
      for (final key in vaultBackupStoreKeys) {
        expect(fixture.containsKey(key), isFalse, reason: key);
      }
      expect(fixture.containsKey('manifest'), isFalse);
      final check = verifyVaultBackupManifest(fixture);
      expect(check.errors, isEmpty);
      expect(check.isLegacy, isTrue);
    });

    test('golden v2 fixture manifest verifies against recomputed digests',
        () async {
      final fixture = await loadFixture('golden_backup_v2.json');
      expect(fixture['version'], 2);
      final manifest = fixture['manifest'] as Map<String, dynamic>;
      expect(manifest['format_version'], 1);
      expect(manifest['app_version'], '1.0.0-golden');
      final check = verifyVaultBackupManifest(fixture);
      expect(check.errors, isEmpty);
      expect(check.isLegacy, isFalse);
      for (final key in vaultBackupStoreKeys) {
        final stored = (manifest['stores'] as Map<String, dynamic>)[key]
            as Map<String, dynamic>;
        final recomputed = vaultBackupStoreDigest(
          fixture[key] as String,
        );
        expect(stored['bytes'], recomputed['bytes'], reason: key);
        expect(stored['sha256'], recomputed['sha256'], reason: key);
      }
    });

    test('golden v2 store payloads parse as valid store exports', () async {
      final fixture = await loadFixture('golden_backup_v2.json');
      final sentinel = jsonDecode(fixture[vaultBackupSentinelKey] as String)
          as Map<String, dynamic>;
      expect(
        (sentinel['hits'] as List)
            .map((h) => (h as Map<String, dynamic>)['id']),
        ['n1'],
      );
      final vectorBytes =
          base64Decode(fixture[vaultBackupVectorsKey] as String);
      GhostVectorIndex.validateIndexBytes(vectorBytes);
      expect(
        ByteData.sublistView(vectorBytes).getUint32(16, Endian.little),
        1,
      );
      final memory = jsonDecode(fixture[vaultBackupMemoryKey] as String)
          as Map<String, dynamic>;
      expect(
        (memory['history'] as List)
            .map((r) => (r as Map<String, dynamic>)['path']),
        ['/music/new.mp3'],
      );
      final library = jsonDecode(fixture[vaultBackupLibraryKey] as String)
          as Map<String, dynamic>;
      expect(library['schemaVersion'], 1);
      expect(
        (library['playlists'] as List)
            .map((p) => (p as Map<String, dynamic>)['name']),
        ['New List'],
      );
    });

    test('golden v2 encrypted archive pins the SOV2:P:600000: format',
        () async {
      final text =
          await File('test/fixtures/golden_backup_v2.sov2').readAsString();
      final payload = text.trim();
      expect(payload.startsWith('SOV2:P:600000:'), isTrue);
      final parts = payload.split(':');
      expect(parts.length, 6);
      final salt = base64Decode(parts[3]);
      final iv = base64Decode(parts[4]);
      final cipher = base64Decode(parts[5]);
      expect(salt.length, 16);
      expect(iv.length, 12);
      expect(cipher.length, greaterThan(16));
    });
  });
}
