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
import 'package:sovereign_tagger/core/vault_rollback.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _storageChannel = MethodChannel('com.sovereign.tagger/storage');

const Map<String, Object> _oldPrefs = <String, Object>{
  'acr_host': 'old-host',
  'crossfade_duration': 1.5,
  'gapless_enabled': false,
  'accent_color': 0xFF112233,
  'fx_backdrop_enabled': false,
  'fx_backdrop_intensity': 0.5,
  'eq15_band_0': 1.0,
  'eq15_band_3': -2.0,
  'persist_queue': '{"paths":["/old.mp3"]}',
  'persist_queue_pos': '{"index":0,"positionMs":0}',
};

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

Map<String, dynamic> _newBackupSections() => <String, dynamic>{
      'settings': <String, dynamic>{
        'acr_host': 'new-host',
        'crossfade_duration': 3.0,
        'gapless_enabled': true,
        'accent_color': 0xFF445566,
        'fx_backdrop_enabled': true,
        'fx_backdrop_intensity': 1.2,
        'genius_key': 'new-genius',
      },
      'eq_presets': <String, dynamic>{'band_0': 2.5, 'band_3': 0.0},
      'playlists': <String, dynamic>{
        'persist_queue': <String, dynamic>{
          'paths': ['/new.mp3'],
          'index': 1,
          'positionMs': 5000,
        },
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = SentinelStore.instance;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory sandbox;
  late Directory supportDir;
  late Map<String, String> fakeSecrets;

  File vectorFile() =>
      File('${supportDir.path}/embedding_gemma/ghost_vectors.bin');

  Directory journalDir() =>
      Directory('${sandbox.path}/$vaultRollbackDirName');

  Future<String> fakeReadSecret(String key) async => fakeSecrets[key] ?? '';

  Future<void> fakeWriteSecret(String key, String value) async {
    if (value.isEmpty) {
      fakeSecrets.remove(key);
    } else {
      fakeSecrets[key] = value;
    }
  }

  Future<void> seedState({
    List<String> sentinelIds = const ['h1', 'h2'],
    int vectorCount = 2,
    List<String> playPaths = const ['/music/a.mp3', '/music/b.mp3'],
    String playlistName = 'Road Trip',
  }) async {
    await store.upsertAll(sentinelIds.map(_hit).toList());
    if (vectorCount > 0) {
      final file = vectorFile();
      await file.parent.create(recursive: true);
      await file.writeAsBytes(_vectorBin(count: vectorCount));
    }
    await GhostMemory.ensureLoaded();
    for (final path in playPaths) {
      await GhostMemory.recordPlay(
        path: path,
        title: 'Test $path',
        artist: 'SAMPLE ANCESTOR A',
      );
    }
    await PlaylistStore.load();
    PlaylistStore.create(playlistName, playPaths);
    PlaylistStore.toggleFavorite(playPaths.first);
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

  Future<Map<String, dynamic>> buildNewPayload() async {
    await wipeAllFour();
    await seedState(
      sentinelIds: const ['n1'],
      vectorCount: 1,
      playPaths: const ['/music/new.mp3'],
      playlistName: 'New List',
    );
    final payload = await buildVaultBackupPayload();
    payload.addAll(_newBackupSections());
    await wipeAllFour();
    await seedState();
    return payload;
  }

  Future<void> assertOldPrefs(SharedPreferences prefs) async {
    expect(prefs.getString('acr_host'), 'old-host');
    expect(prefs.getDouble('crossfade_duration'), 1.5);
    expect(prefs.getBool('gapless_enabled'), isFalse);
    expect(prefs.getInt('accent_color'), 0xFF112233);
    expect(prefs.getBool('fx_backdrop_enabled'), isFalse);
    expect(prefs.getDouble('fx_backdrop_intensity'), 0.5);
    expect(prefs.getDouble('eq15_band_0'), 1.0);
    expect(prefs.getDouble('eq15_band_3'), -2.0);
    expect(prefs.getString('persist_queue'), '{"paths":["/old.mp3"]}');
    expect(prefs.getString('persist_queue_pos'), '{"index":0,"positionMs":0}');
  }

  Future<void> assertOldStores() async {
    await store.ensureLoaded();
    expect(store.allHits.map((h) => h.id), ['h1', 'h2']);
    expect(await GhostVectorIndex.instance.exportIndexBytes(),
        _vectorBin(count: 2));
    expect(
      GhostMemory.history.map((r) => r.path),
      containsAll(<String>['/music/a.mp3', '/music/b.mp3']),
    );
    expect(GhostMemory.history, hasLength(2));
    await PlaylistStore.load();
    expect(
      PlaylistStore.playlists.value.map((p) => p.name),
      ['Road Trip'],
    );
    expect(PlaylistStore.isFavorite('/music/a.mp3'), isTrue);
  }

  Future<void> assertNewStores() async {
    await store.ensureLoaded();
    expect(store.allHits.map((h) => h.id), ['n1']);
    expect(await GhostVectorIndex.instance.exportIndexBytes(),
        _vectorBin(count: 1));
    expect(GhostMemory.history.map((r) => r.path), ['/music/new.mp3']);
    await PlaylistStore.load();
    expect(
      PlaylistStore.playlists.value.map((p) => p.name),
      ['New List'],
    );
    expect(PlaylistStore.isFavorite('/music/new.mp3'), isTrue);
  }

  setUpAll(() {
    final build = Directory('build')..createSync(recursive: true);
    sandbox = build.createTempSync('settings_restore_').absolute;
    supportDir =
        Directory('${sandbox.path}/support')..createSync(recursive: true);
    messenger.setMockMethodCallHandler(_pathProvider, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return sandbox.path;
      }
      if (call.method == 'getApplicationSupportDirectory') {
        return supportDir.path;
      }
      throw StateError('Unexpected path-provider method ${call.method}');
    });
    messenger.setMockMethodCallHandler(_storageChannel, (call) async {
      if (call.method == 'getFreeSpaceBytes') {
        return 1 << 30;
      }
      throw StateError('Unexpected storage method ${call.method}');
    });
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(_pathProvider, null);
    messenger.setMockMethodCallHandler(_storageChannel, null);
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  setUp(() async {
    store.resetForTest();
    PlaylistStore.resetForTest();
    GhostMemory.resetForTest();
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues(Map<String, Object>.of(_oldPrefs));
    fakeSecrets = <String, String>{
      'genius_key': 'old-genius',
      'acr_key': 'old-acr',
    };
    if (await journalDir().exists()) {
      await journalDir().delete(recursive: true);
    }
    await wipeAllFour();
    await seedState();
  });

  group('T2A staged restore with rollback', () {
    test('staged restore applies everything and deletes the journal',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isTrue);
      expect(result.rolledBack, isFalse);
      expect(
        result.restored,
        <String>[
          'Settings',
          'EQ',
          'Queue',
          'Sentinel index',
          'Vector index',
          'Play history',
          'Playlists',
        ],
      );
      expect(prefs.getString('acr_host'), 'new-host');
      expect(prefs.getDouble('crossfade_duration'), 3.0);
      expect(prefs.getBool('gapless_enabled'), isTrue);
      expect(prefs.getInt('accent_color'), 0xFF445566);
      expect(prefs.getBool('fx_backdrop_enabled'), isTrue);
      expect(prefs.getDouble('fx_backdrop_intensity'), 1.2);
      expect(prefs.getDouble('eq15_band_0'), 2.5);
      expect(prefs.getDouble('eq15_band_3'), 0.0);
      expect(prefs.getString('persist_queue'), '{"paths":["/new.mp3"]}');
      expect(
        prefs.getString('persist_queue_pos'),
        '{"index":1,"positionMs":5000}',
      );
      expect(fakeSecrets['genius_key'], 'new-genius');
      expect(fakeSecrets['acr_key'], 'old-acr');
      await assertNewStores();
      expect(await journalDir().exists(), isFalse);
    });

    test('store failure after the settings write rolls everything back',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final realStores = VaultBackupStores.defaults();
      var memoryRestores = 0;
      final stores = realStores.copyWith(
        restoreMemory: (blob) async {
          memoryRestores++;
          if (memoryRestores == 1) {
            throw StateError('simulated memory restore failure');
          }
          await realStores.restoreMemory(blob);
        },
      );
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        stores: stores,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isTrue);
      expect(result.rollbackErrors, isEmpty);
      expect(result.failed, hasLength(1));
      expect(result.failed.first, startsWith('Play history:'));
      expect(result.journalRetained, isTrue);
      expect(result.journalPath, journalDir().path);
      expect(
        await File('${journalDir().path}/$vaultRollbackJournalName').exists(),
        isTrue,
      );
      await assertOldPrefs(prefs);
      expect(fakeSecrets['genius_key'], 'old-genius');
      await assertOldStores();
    });

    test('corrupt store in the payload refuses before anything is written',
        () async {
      final payload = await buildNewPayload();
      payload[vaultBackupSentinelKey] = '{not json';
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, hasLength(1));
      expect(result.failed.first, startsWith('Sentinel index:'));
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      expect(fakeSecrets['genius_key'], 'old-genius');
      await assertOldStores();
    });

    test('snapshot failure aborts before any write', () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final stores = VaultBackupStores.defaults().copyWith(
        exportSentinel: () async =>
            throw const FileSystemException('simulated export failure'),
      );
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        stores: stores,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, hasLength(1));
      expect(result.failed.first, startsWith('Snapshot failed:'));
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });

    test('v1 backup applies settings only and skips the vault stores',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 1,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isTrue);
      expect(result.restored, <String>['Settings', 'EQ', 'Queue']);
      expect(prefs.getString('acr_host'), 'new-host');
      expect(fakeSecrets['genius_key'], 'new-genius');
      await assertOldStores();
      expect(await journalDir().exists(), isFalse);
    });

    test('absent vector index and memory roll back to absent', () async {
      await wipeAllFour();
      await store.upsertAll([_hit('h1')]);
      await PlaylistStore.load();
      PlaylistStore.create('Road Trip', ['/music/a.mp3']);
      await wipeAllFour();
      await seedState(
        sentinelIds: const ['n1'],
        vectorCount: 1,
        playPaths: const ['/music/new.mp3'],
        playlistName: 'New List',
      );
      final payload = await buildVaultBackupPayload();
      payload.addAll(_newBackupSections());
      await wipeAllFour();
      await store.upsertAll([_hit('h1')]);
      await PlaylistStore.load();
      PlaylistStore.create('Road Trip', ['/music/a.mp3']);
      final prefs = await SharedPreferences.getInstance();
      final realStores = VaultBackupStores.defaults();
      var memoryRestores = 0;
      final stores = realStores.copyWith(
        restoreMemory: (blob) async {
          memoryRestores++;
          if (memoryRestores == 1) {
            throw StateError('simulated memory restore failure');
          }
          await realStores.restoreMemory(blob);
        },
      );
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        stores: stores,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.rolledBack, isTrue);
      expect(result.rollbackErrors, isEmpty);
      expect(await GhostVectorIndex.instance.exportIndexBytes(), isNull);
      expect(GhostMemory.history, isEmpty);
      await store.ensureLoaded();
      expect(store.allHits.map((h) => h.id), ['h1']);
      await PlaylistStore.load();
      expect(
        PlaylistStore.playlists.value.map((p) => p.name),
        ['Road Trip'],
      );
      await assertOldPrefs(prefs);
    });

    test('retained journal recovers the pre-restore state', () async {
      final prefs = await SharedPreferences.getInstance();
      final snapshot = await captureRollbackSnapshot(
        prefs: prefs,
        readSecret: fakeReadSecret,
      );
      await writeRollbackJournal(snapshot, sandbox);
      expect(
        await File('${journalDir().path}/$vaultRollbackJournalName').exists(),
        isTrue,
      );
      await wipeAllFour();
      await seedState(
        sentinelIds: const ['n1'],
        vectorCount: 1,
        playPaths: const ['/music/new.mp3'],
        playlistName: 'New List',
      );
      await prefs.setString('acr_host', 'new-host');
      final errors = await recoverRetainedJournal(
        prefs: prefs,
        docsDir: sandbox,
      );
      expect(errors, isEmpty);
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });
  });

  group('T2B manifest + schema versioning', () {
    test('manifest carries app_version and per-store digests', () async {
      final payload = await buildNewPayload();
      final manifest = buildVaultBackupManifest(
        payload,
        appVersion: '1.0.0-test',
        createdAt: '2026-12-06T00:00:00Z',
      );
      expect(manifest['format_version'], 1);
      expect(manifest['app_version'], '1.0.0-test');
      expect(manifest['created_at'], '2026-12-06T00:00:00Z');
      final stores = manifest['stores'] as Map<String, dynamic>;
      expect(
        stores.keys.toSet(),
        <String>{
          vaultBackupSentinelKey,
          vaultBackupVectorsKey,
          vaultBackupMemoryKey,
          vaultBackupLibraryKey,
        },
      );
      final sentinelDigest =
          stores[vaultBackupSentinelKey] as Map<String, dynamic>;
      final expected = vaultBackupStoreDigest(
        payload[vaultBackupSentinelKey] as String,
      );
      expect(sentinelDigest['bytes'], expected['bytes']);
      expect(sentinelDigest['sha256'], expected['sha256']);
      final stamped = Map<String, dynamic>.of(payload)
        ..['manifest'] = manifest;
      final check = verifyVaultBackupManifest(stamped);
      expect(check.errors, isEmpty);
      expect(check.isLegacy, isFalse);
    });

    test('tampered store fails manifest verification and refuses restore',
        () async {
      final payload = await buildNewPayload();
      payload['manifest'] = buildVaultBackupManifest(
        payload,
        appVersion: '1.0.0-test',
      );
      final sentinel = payload[vaultBackupSentinelKey] as String;
      payload[vaultBackupSentinelKey] = sentinel.replaceFirst('n1', 'nx');
      final check = verifyVaultBackupManifest(payload);
      expect(check.errors, <String>['Sentinel index digest mismatch']);
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, <String>['Sentinel index digest mismatch']);
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });

    test('legacy backup without a manifest restores with a notice',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isTrue);
      expect(
        result.warnings,
        <String>[
          'Legacy backup — no integrity manifest; digests not verified.',
        ],
      );
      await assertNewStores();
      expect(await journalDir().exists(), isFalse);
    });

    test('v1 restore warns that the vault stores were not included',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 1,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isTrue);
      expect(result.restored, <String>['Settings', 'EQ', 'Queue']);
      expect(
        result.warnings,
        <String>[
          'Legacy backup — no integrity manifest; digests not verified.',
          'Vault stores not included in this backup (v1); settings, EQ, and queue restored only.',
        ],
      );
      await assertOldStores();
      expect(await journalDir().exists(), isFalse);
    });

    test('playlist export stamps schemaVersion; import refuses future versions',
        () async {
      await PlaylistStore.load();
      final exported = PlaylistStore.exportLibraryJson();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], 1);
      final future = Map<String, dynamic>.of(decoded)..['schemaVersion'] = 2;
      await expectLater(
        PlaylistStore.importLibraryJson(jsonEncode(future)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Unsupported playlist library schema'),
          ),
        ),
      );
      expect(
        PlaylistStore.playlists.value.map((p) => p.name),
        ['Road Trip'],
      );
      final badType = Map<String, dynamic>.of(decoded)
        ..['schemaVersion'] = 'one';
      await expectLater(
        PlaylistStore.importLibraryJson(jsonEncode(badType)),
        throwsA(isA<FormatException>()),
      );
      final legacy = Map<String, dynamic>.of(decoded)
        ..remove('schemaVersion');
      await PlaylistStore.importLibraryJson(jsonEncode(legacy));
      expect(
        PlaylistStore.playlists.value.map((p) => p.name),
        ['Road Trip'],
      );
    });

    test('library schemaVersion above 1 is refused before any write',
        () async {
      final payload = await buildNewPayload();
      final library =
          jsonDecode(payload[vaultBackupLibraryKey] as String)
              as Map<String, dynamic>;
      library['schemaVersion'] = 2;
      payload[vaultBackupLibraryKey] = jsonEncode(library);
      payload['manifest'] = buildVaultBackupManifest(
        payload,
        appVersion: '1.0.0-test',
      );
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, hasLength(1));
      expect(
        result.failed.first,
        contains('Unsupported playlist library schema'),
      );
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });
  });

  group('T2C free-space preflight', () {
    test('thresholds are 2x for backup and 2.2x for restore staging', () {
      expect(backupFreeSpaceRequiredBytes(100), 200);
      expect(backupFreeSpaceRequiredBytes(0), 0);
      expect(restoreFreeSpaceRequiredBytes(100), 220);
      expect(restoreFreeSpaceRequiredBytes(101), 223);
    });

    test('insufficient staging space refuses before anything is written',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        freeSpaceBytes: (_) async => 10,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, hasLength(1));
      expect(
        result.failed.first,
        contains('Insufficient free space for restore staging'),
      );
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      expect(fakeSecrets['genius_key'], 'old-genius');
      await assertOldStores();
    });

    test('free-space query failure refuses before anything is written',
        () async {
      final payload = await buildNewPayload();
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        freeSpaceBytes: (_) async =>
            throw StateError('simulated free-space failure'),
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, hasLength(1));
      expect(result.failed.first, startsWith('Free-space check failed:'));
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });

    test('staging space exactly at the threshold proceeds', () async {
      final payload = await buildNewPayload();
      final payloadBytes = utf8.encode(jsonEncode(payload)).length;
      final required = restoreFreeSpaceRequiredBytes(payloadBytes);
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        payload,
        backupVersion: 2,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        freeSpaceBytes: (_) async => required,
        docsDir: sandbox,
      );
      expect(result.succeeded, isTrue);
      expect(result.rolledBack, isFalse);
      await assertNewStores();
      expect(await journalDir().exists(), isFalse);
    });
  });

  group('T2D golden archive fixtures', () {
    Future<Map<String, dynamic>> loadFixture(String name) async {
      final text = await File('test/fixtures/$name').readAsString();
      return jsonDecode(text) as Map<String, dynamic>;
    }

    Future<StagedRestoreResult> restoreFixture(
      Map<String, dynamic> fixture,
      SharedPreferences prefs,
    ) {
      return runStagedBackupRestore(
        fixture,
        backupVersion: fixture['version'] as int,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
    }

    test('golden v1 fixture restores settings, EQ and queue only', () async {
      final fixture = await loadFixture('golden_backup_v1.json');
      final prefs = await SharedPreferences.getInstance();
      final result = await restoreFixture(fixture, prefs);
      expect(result.succeeded, isTrue);
      expect(result.rolledBack, isFalse);
      expect(result.restored, <String>['Settings', 'EQ', 'Queue']);
      expect(
        result.warnings,
        contains(
          'Vault stores not included in this backup (v1); settings, EQ, and queue restored only.',
        ),
      );
      expect(prefs.getString('acr_host'), 'new-host');
      expect(prefs.getDouble('crossfade_duration'), 3.0);
      expect(prefs.getBool('gapless_enabled'), isTrue);
      expect(prefs.getInt('accent_color'), 0xFF445566);
      expect(prefs.getDouble('eq15_band_0'), 2.5);
      expect(prefs.getDouble('eq15_band_3'), 0.0);
      expect(prefs.getString('persist_queue'), '{"paths":["/new.mp3"]}');
      expect(
        prefs.getString('persist_queue_pos'),
        '{"index":1,"positionMs":5000}',
      );
      expect(fakeSecrets['genius_key'], 'new-genius');
      await assertOldStores();
      expect(await journalDir().exists(), isFalse);
    });

    test('golden v2 fixture restores everything', () async {
      final fixture = await loadFixture('golden_backup_v2.json');
      final prefs = await SharedPreferences.getInstance();
      final result = await restoreFixture(fixture, prefs);
      expect(result.succeeded, isTrue);
      expect(result.rolledBack, isFalse);
      expect(
        result.restored,
        <String>[
          'Settings',
          'EQ',
          'Queue',
          'Sentinel index',
          'Vector index',
          'Play history',
          'Playlists',
        ],
      );
      expect(result.warnings, isEmpty);
      expect(prefs.getString('acr_host'), 'new-host');
      expect(fakeSecrets['genius_key'], 'new-genius');
      await assertNewStores();
      expect(await journalDir().exists(), isFalse);
    });

    test('golden v1 then v2 upgrades to the v2 state', () async {
      final v1 = await loadFixture('golden_backup_v1.json');
      final v2 = await loadFixture('golden_backup_v2.json');
      final prefs = await SharedPreferences.getInstance();
      final first = await restoreFixture(v1, prefs);
      expect(first.succeeded, isTrue);
      await assertOldStores();
      final second = await restoreFixture(v2, prefs);
      expect(second.succeeded, isTrue);
      await assertNewStores();
      expect(prefs.getString('acr_host'), 'new-host');
      expect(await journalDir().exists(), isFalse);
    });

    test('future envelope version refuses before anything is written',
        () async {
      final fixture = await loadFixture('golden_backup_v2.json');
      fixture['version'] = 999;
      final prefs = await SharedPreferences.getInstance();
      final result = await runStagedBackupRestore(
        fixture,
        backupVersion: 999,
        prefs: prefs,
        readSecret: fakeReadSecret,
        writeSecret: fakeWriteSecret,
        docsDir: sandbox,
      );
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, <String>['Unsupported backup version: 999.']);
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      expect(fakeSecrets['genius_key'], 'old-genius');
      await assertOldStores();
    });

    test('one flipped byte in the golden v2 sentinel store refuses restore',
        () async {
      final fixture = await loadFixture('golden_backup_v2.json');
      final sentinel = fixture[vaultBackupSentinelKey] as String;
      fixture[vaultBackupSentinelKey] =
          sentinel.replaceFirst('n1', 'nx');
      final prefs = await SharedPreferences.getInstance();
      final result = await restoreFixture(fixture, prefs);
      expect(result.succeeded, isFalse);
      expect(result.rolledBack, isFalse);
      expect(result.failed, <String>['Sentinel index digest mismatch']);
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      expect(fakeSecrets['genius_key'], 'old-genius');
      await assertOldStores();
    });

    test('backup version gate accepts 1 and 2 and nothing else', () {
      expect(isSupportedBackupVersion(1), isTrue);
      expect(isSupportedBackupVersion(2), isTrue);
      expect(isSupportedBackupVersion(0), isFalse);
      expect(isSupportedBackupVersion(3), isFalse);
      expect(isSupportedBackupVersion(999), isFalse);
      expect(isSupportedBackupVersion('2'), isFalse);
      expect(isSupportedBackupVersion(null), isFalse);
    });
  });

  group('T2E boot hook: retained-journal recovery at boot', () {
    test('boot recovers a retained journal and deletes it', () async {
      final prefs = await SharedPreferences.getInstance();
      final snapshot = await captureRollbackSnapshot(
        prefs: prefs,
        readSecret: fakeReadSecret,
      );
      await writeRollbackJournal(snapshot, sandbox);
      expect(
        await File('${journalDir().path}/$vaultRollbackJournalName').exists(),
        isTrue,
      );
      await wipeAllFour();
      await seedState(
        sentinelIds: const ['n1'],
        vectorCount: 1,
        playPaths: const ['/music/new.mp3'],
        playlistName: 'New List',
      );
      await prefs.setString('acr_host', 'new-host');
      final recovery = await recoverRetainedJournalIfPresent(
        prefs: prefs,
        docsDir: sandbox,
      );
      expect(recovery.journalFound, isTrue);
      expect(recovery.errors, isEmpty);
      expect(recovery.recovered, isTrue);
      expect(await journalDir().exists(), isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });

    test('boot with no retained journal is a no-op', () async {
      final prefs = await SharedPreferences.getInstance();
      expect(await journalDir().exists(), isFalse);
      final recovery = await recoverRetainedJournalIfPresent(
        prefs: prefs,
        docsDir: sandbox,
      );
      expect(recovery.journalFound, isFalse);
      expect(recovery.errors, isEmpty);
      expect(recovery.recovered, isFalse);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });

    test('corrupt retained journal surfaces errors and keeps the journal',
        () async {
      final prefs = await SharedPreferences.getInstance();
      await journalDir().create(recursive: true);
      final journalFile =
          File('${journalDir().path}/$vaultRollbackJournalName');
      await journalFile.writeAsString('not-json{');
      final recovery = await recoverRetainedJournalIfPresent(
        prefs: prefs,
        docsDir: sandbox,
      );
      expect(recovery.journalFound, isTrue);
      expect(recovery.errors, isNotEmpty);
      expect(recovery.recovered, isFalse);
      expect(await journalFile.exists(), isTrue);
      await assertOldPrefs(prefs);
      await assertOldStores();
    });
  });
}
