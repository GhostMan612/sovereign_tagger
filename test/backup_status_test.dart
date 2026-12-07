// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/backup_status.dart';
import 'package:sovereign_tagger/core/vault_backup.dart';

VaultBackupStores _fakeStores({
  Future<void> Function(String)? restoreSentinel,
  Future<void> Function(String)? restoreVectors,
  Future<void> Function(String)? restoreMemory,
  Future<void> Function(String)? restoreLibrary,
}) {
  return VaultBackupStores.defaults().copyWith(
    exportSentinel: () async => '{"hits":[]}',
    exportVectors: () async => 'AAEC',
    exportMemory: () async => '{"history":[]}',
    exportLibrary: () async => '{"playlists":[]}',
    restoreSentinel: restoreSentinel ?? (_) async {},
    restoreVectors: restoreVectors ?? (_) async {},
    restoreMemory: restoreMemory ?? (_) async {},
    restoreLibrary: restoreLibrary ?? (_) async {},
  );
}

Map<String, dynamic> _backedUpPayload() {
  final payload = <String, dynamic>{
    vaultBackupSentinelKey: '{"hits":[]}',
    vaultBackupVectorsKey: 'AAEC',
    vaultBackupMemoryKey: '{"history":[]}',
    vaultBackupLibraryKey: '{"playlists":[]}',
  };
  payload['manifest'] =
      buildVaultBackupManifest(payload, appVersion: 'test-1.0');
  return payload;
}

void main() {
  group('failure taxonomy', () {
    test('six states: one ok, one empty, four failure states', () {
      expect(VaultStoreState.values, hasLength(6));
      expect(VaultStoreState.backedUp.isFailure, isFalse);
      expect(VaultStoreState.empty.isFailure, isFalse);
      expect(VaultStoreState.quotaExceeded.isFailure, isTrue);
      expect(VaultStoreState.notAllowed.isFailure, isTrue);
      expect(VaultStoreState.corrupt.isFailure, isTrue);
      expect(VaultStoreState.unknownError.isFailure, isTrue);
    });

    test('classifier maps error kinds to states', () {
      expect(
        classifyVaultStoreError(const FormatException('bad json')),
        VaultStoreState.corrupt,
      );
      expect(
        classifyVaultStoreError(
          const FileSystemException('No space left on device'),
        ),
        VaultStoreState.quotaExceeded,
      );
      expect(
        classifyVaultStoreError(
          const FileSystemException('No space left on device (ENOSPC)'),
        ),
        VaultStoreState.quotaExceeded,
      );
      expect(
        classifyVaultStoreError(
          const FileSystemException('simulated export failure'),
        ),
        VaultStoreState.unknownError,
      );
      expect(
        classifyVaultStoreError(
          StateError('Playlist library failed to load: boom'),
        ),
        VaultStoreState.notAllowed,
      );
      expect(
        classifyVaultStoreError(Exception('boom')),
        VaultStoreState.unknownError,
      );
      expect(
        classifyVaultStoreError(
          const VaultBackupFailure('x', 'y', VaultStoreState.corrupt),
        ),
        VaultStoreState.corrupt,
      );
    });

    test('VaultBackupFailure carries its classified state', () {
      const failure = VaultBackupFailure('Play history', 'boom');
      expect(failure.state, VaultStoreState.unknownError);
      expect(failure.toString(), contains('Play history'));
      expect(failure.toString(), contains('[UNKNOWN ERROR]'));
      const quota = VaultBackupFailure(
        'Play history',
        'boom',
        VaultStoreState.quotaExceeded,
      );
      expect(quota.toString(), contains('[QUOTA EXCEEDED]'));
    });

    test('export failure names its state instead of just failing', () async {
      final stores = _fakeStores().copyWith(
        exportMemory: () async =>
            throw const FileSystemException('No space left on device'),
      );
      await expectLater(
        buildVaultBackupPayload(stores: stores),
        throwsA(
          isA<VaultBackupFailure>()
              .having((e) => e.store, 'store', 'Play history')
              .having((e) => e.state, 'state', VaultStoreState.quotaExceeded),
        ),
      );
    });

    test('gate errors map to per-store corrupt outcomes', () {
      final outcomes = vaultStoreOutcomesFromErrors(<String>[
        'Play history digest mismatch',
        'Vector index: boom',
        'unrelated global error',
      ]);
      expect(outcomes, hasLength(2));
      expect(outcomes[0].storeKey, vaultBackupMemoryKey);
      expect(outcomes[0].state, VaultStoreState.corrupt);
      expect(outcomes[1].storeKey, vaultBackupVectorsKey);
      expect(vaultStoreKeyForLabel('Playlists'), vaultBackupLibraryKey);
      expect(vaultStoreKeyForLabel('Nope'), isNull);
    });
  });

  group('restore outcomes', () {
    test('clean restore reports all four stores backed up', () async {
      final result =
          await restoreVaultBackupPayload(_backedUpPayload(), stores: _fakeStores());
      expect(result.failed, isEmpty);
      expect(result.restored, hasLength(4));
      expect(
        result.outcomes.map((o) => o.state).toSet(),
        <VaultStoreState>{VaultStoreState.backedUp},
      );
      expect(
        result.outcomes.map((o) => o.storeKey),
        vaultBackupStoreKeys,
      );
    });

    test('a corrupt store reports CORRUPT while the rest restore', () async {
      final payload = _backedUpPayload();
      final result = await restoreVaultBackupPayload(
        payload,
        stores: _fakeStores(
          restoreVectors: (_) async =>
              throw const FormatException('not base64'),
        ),
      );
      expect(result.failed, hasLength(1));
      expect(result.failed.first, startsWith('Vector index:'));
      final vectorOutcome = result.outcomes.firstWhere(
        (o) => o.storeKey == vaultBackupVectorsKey,
      );
      expect(vectorOutcome.state, VaultStoreState.corrupt);
      expect(vectorOutcome.display, contains('Vector index: CORRUPT'));
      for (final key in <String>[
        vaultBackupSentinelKey,
        vaultBackupMemoryKey,
        vaultBackupLibraryKey,
      ]) {
        expect(
          result.outcomes
              .firstWhere((o) => o.storeKey == key)
              .state,
          VaultStoreState.backedUp,
        );
      }
    });

    test('a missing store reports EMPTY, not a failure', () async {
      final payload = _backedUpPayload()..remove(vaultBackupVectorsKey);
      final result =
          await restoreVaultBackupPayload(payload, stores: _fakeStores());
      expect(result.failed, isEmpty);
      final vectorOutcome = result.outcomes.firstWhere(
        (o) => o.storeKey == vaultBackupVectorsKey,
      );
      expect(vectorOutcome.state, VaultStoreState.empty);
      expect(vectorOutcome.isFailure, isFalse);
    });

    test('a non-string payload reports CORRUPT', () async {
      final payload = _backedUpPayload()
        ..[vaultBackupMemoryKey] = 42;
      final result =
          await restoreVaultBackupPayload(payload, stores: _fakeStores());
      expect(result.failed, hasLength(1));
      expect(
        result.outcomes
            .firstWhere((o) => o.storeKey == vaultBackupMemoryKey)
            .state,
        VaultStoreState.corrupt,
      );
    });
  });

  group('sampled integrity verification', () {
    test('percent 100 passes a clean backup', () async {
      final result = await checkVaultBackupIntegrity(
        _backedUpPayload(),
        percent: 100,
        seed: 7,
      );
      expect(result.ran, isTrue);
      expect(result.passed, isTrue);
      expect(result.checkedStores, 4);
      expect(result.checkedBytes, result.sampleBytes);
      expect(result.badStores, isEmpty);
      expect(
        result.outcomes.map((o) => o.state).toSet(),
        <VaultStoreState>{VaultStoreState.backedUp},
      );
    });

    test('percent 100 catches a corrupted store', () async {
      final payload = _backedUpPayload();
      payload[vaultBackupMemoryKey] = '{"history":["tampered"]}';
      final result = await checkVaultBackupIntegrity(
        payload,
        percent: 100,
        seed: 7,
      );
      expect(result.passed, isFalse);
      expect(result.badStores, <String>[vaultBackupMemoryKey]);
      final outcome = result.outcomes.firstWhere(
        (o) => o.storeKey == vaultBackupMemoryKey,
      );
      expect(outcome.state, VaultStoreState.corrupt);
      expect(outcome.display, contains('Play history: CORRUPT'));
      expect(result.checkedBytes, lessThan(result.sampleBytes));
    });

    test('percent 0 checks nothing and passes', () async {
      final result = await checkVaultBackupIntegrity(
        _backedUpPayload(),
        percent: 0,
      );
      expect(result.passed, isTrue);
      expect(result.checkedStores, 0);
      expect(result.sampleBytes, 0);
      expect(result.checkedBytes, 0);
    });

    test('progress reports per-store completion ending at 100 percent',
        () async {
      final seen = <BackupCheckProgress>[];
      final result = await checkVaultBackupIntegrity(
        _backedUpPayload(),
        percent: 100,
        seed: 7,
        onProgress: seen.add,
      );
      expect(result.passed, isTrue);
      expect(seen, hasLength(4));
      expect(seen.last.perMille, 1000);
      expect(seen.last.fraction, 1.0);
      expect(seen.last.checkedStores, 4);
      expect(seen.last.totalStores, 4);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i].checkedBytes, greaterThan(seen[i - 1].checkedBytes));
      }
    });

    test('legacy backup without a manifest cannot be sampled', () async {
      final payload = _backedUpPayload()..remove('manifest');
      final result = await checkVaultBackupIntegrity(payload, percent: 100);
      expect(result.ran, isFalse);
      expect(result.passed, isFalse);
      expect(result.error, contains('legacy'));
    });

    test('malformed manifest entry is a corrupt store', () async {
      final payload = _backedUpPayload();
      final manifest = payload['manifest'] as Map<String, dynamic>;
      final stores = manifest['stores'] as Map<String, dynamic>;
      (stores[vaultBackupMemoryKey] as Map<String, dynamic>)
          .remove('sha256');
      final result = await checkVaultBackupIntegrity(
        payload,
        percent: 100,
        seed: 7,
      );
      expect(result.passed, isFalse);
      expect(result.badStores, contains(vaultBackupMemoryKey));
    });

    test('sampling is deterministic for a fixed seed', () async {
      final payload = _backedUpPayload();
      final first = await checkVaultBackupIntegrity(
        payload,
        percent: 25,
        seed: 42,
      );
      final second = await checkVaultBackupIntegrity(
        payload,
        percent: 25,
        seed: 42,
      );
      expect(first.checkedBytes, second.checkedBytes);
      expect(
        first.outcomes.map((o) => o.storeKey),
        second.outcomes.map((o) => o.storeKey),
      );
      expect(first.sampleBytes, greaterThan(0));
      expect(first.checkedStores, lessThan(4));
    });

    test('concurrency 1 and 4 agree', () async {
      final payload = _backedUpPayload();
      payload[vaultBackupLibraryKey] = '{"playlists":["tampered"]}';
      final one = await checkVaultBackupIntegrity(
        payload,
        percent: 100,
        concurrency: 1,
        seed: 7,
      );
      final four = await checkVaultBackupIntegrity(
        payload,
        percent: 100,
        concurrency: 4,
        seed: 7,
      );
      expect(one.badStores, four.badStores);
      expect(one.checkedBytes, four.checkedBytes);
      expect(one.passed, isFalse);
    });

    test('percent out of range throws', () async {
      await expectLater(
        checkVaultBackupIntegrity(_backedUpPayload(), percent: 101),
        throwsArgumentError,
      );
      await expectLater(
        checkVaultBackupIntegrity(_backedUpPayload(), percent: -1),
        throwsArgumentError,
      );
    });
  });
}
