// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
// SPDX-FileCopyrightText: 2020, 2024 The Calyx Institute
// SPDX-License-Identifier: Apache-2.0
//
// Per-store backup status taxonomy and percent-sampled integrity
// verification, adapted from Seedvault (seedvault-app/seedvault,
// Apache-2.0): Metadata.kt (PackageState — six explicit states, not
// a boolean) and repo/Checker.kt (percent-sampled, concurrent,
// progress-per-mille checking). Adapted to Tagger's four vault
// stores and manifest digests; Tagger's SOV2 AES-256-GCM encryption,
// local-file backend, and rollback journal are unchanged.
// Third-party notice: see LICENSES.md section 2.

import 'dart:io';
import 'dart:math';

import 'package:sovereign_tagger/core/vault_backup.dart';

enum VaultStoreState {
  backedUp,
  empty,
  quotaExceeded,
  notAllowed,
  corrupt,
  unknownError;

  bool get isFailure => this != backedUp && this != empty;

  String get displayName {
    switch (this) {
      case VaultStoreState.backedUp:
        return 'OK';
      case VaultStoreState.empty:
        return 'EMPTY';
      case VaultStoreState.quotaExceeded:
        return 'QUOTA EXCEEDED';
      case VaultStoreState.notAllowed:
        return 'NOT ALLOWED';
      case VaultStoreState.corrupt:
        return 'CORRUPT';
      case VaultStoreState.unknownError:
        return 'UNKNOWN ERROR';
    }
  }
}

VaultStoreState classifyVaultStoreError(Object error) {
  if (error is VaultBackupFailure) return error.state;
  if (error is FormatException) return VaultStoreState.corrupt;
  if (error is FileSystemException) {
    final message = error.message.toLowerCase();
    if (message.contains('no space left') || message.contains('enospc')) {
      return VaultStoreState.quotaExceeded;
    }
    return VaultStoreState.unknownError;
  }
  if (error is StateError) {
    final message = error.message.toLowerCase();
    if (message.contains('failed to load') || message.contains('locked')) {
      return VaultStoreState.notAllowed;
    }
    return VaultStoreState.unknownError;
  }
  final text = error.toString().toLowerCase();
  if (text.contains('digest mismatch')) return VaultStoreState.corrupt;
  if (text.contains('no space left') || text.contains('enospc')) {
    return VaultStoreState.quotaExceeded;
  }
  return VaultStoreState.unknownError;
}

class VaultStoreOutcome {
  const VaultStoreOutcome({
    required this.storeKey,
    required this.state,
    this.detail,
  });

  final String storeKey;
  final VaultStoreState state;
  final String? detail;

  String get label => vaultBackupStoreLabel(storeKey);

  bool get isFailure => state.isFailure;

  String get display {
    final base = '$label: ${state.displayName}';
    return detail == null ? base : '$base — $detail';
  }
}

String? vaultStoreKeyForLabel(String label) {
  for (final key in vaultBackupStoreKeys) {
    if (vaultBackupStoreLabel(key) == label) return key;
  }
  return null;
}

List<VaultStoreOutcome> vaultStoreOutcomesFromErrors(List<String> errors) {
  final outcomes = <VaultStoreOutcome>[];
  for (final error in errors) {
    String? key;
    for (final candidate in vaultBackupStoreKeys) {
      final label = vaultBackupStoreLabel(candidate);
      if (error.startsWith('$label ') || error.startsWith('$label:')) {
        key = candidate;
        break;
      }
    }
    if (key != null) {
      outcomes.add(VaultStoreOutcome(
        storeKey: key,
        state: VaultStoreState.corrupt,
        detail: error,
      ));
    }
  }
  return outcomes;
}

class BackupCheckProgress {
  const BackupCheckProgress({
    required this.checkedBytes,
    required this.sampleBytes,
    required this.checkedStores,
    required this.totalStores,
  });

  final int checkedBytes;
  final int sampleBytes;
  final int checkedStores;
  final int totalStores;

  int get perMille =>
      sampleBytes == 0 ? 1000 : (checkedBytes * 1000) ~/ sampleBytes;

  double get fraction => sampleBytes == 0 ? 1.0 : checkedBytes / sampleBytes;
}

class BackupCheckResult {
  const BackupCheckResult({
    required this.percent,
    required this.checkedBytes,
    required this.sampleBytes,
    required this.badStores,
    required this.outcomes,
    this.error,
  });

  final int percent;
  final int checkedBytes;
  final int sampleBytes;
  final List<String> badStores;
  final List<VaultStoreOutcome> outcomes;
  final String? error;

  bool get ran => error == null;

  bool get passed =>
      error == null && badStores.isEmpty && checkedBytes == sampleBytes;

  int get checkedStores => outcomes.length;
}

class _CheckEntry {
  const _CheckEntry({
    required this.storeKey,
    required this.expectedBytes,
    required this.expectedSha256,
  });

  final String storeKey;
  final int expectedBytes;
  final String expectedSha256;
}

Future<VaultStoreOutcome> _checkOneStore(
  Map<String, dynamic> backup,
  _CheckEntry entry,
) async {
  final value = backup[entry.storeKey];
  if (value is! String || value.isEmpty) {
    return VaultStoreOutcome(
      storeKey: entry.storeKey,
      state: VaultStoreState.corrupt,
      detail: 'Store payload is missing',
    );
  }
  final actual = vaultBackupStoreDigest(value);
  if (actual['bytes'] != entry.expectedBytes ||
      (actual['sha256'] as String).toLowerCase() != entry.expectedSha256) {
    return VaultStoreOutcome(
      storeKey: entry.storeKey,
      state: VaultStoreState.corrupt,
      detail: 'Digest mismatch',
    );
  }
  return VaultStoreOutcome(
    storeKey: entry.storeKey,
    state: VaultStoreState.backedUp,
  );
}

int _storeOrder(String key) {
  final index = vaultBackupStoreKeys.indexOf(key);
  return index < 0 ? vaultBackupStoreKeys.length : index;
}

Future<BackupCheckResult> checkVaultBackupIntegrity(
  Map<String, dynamic> backup, {
  int percent = 25,
  int concurrency = 4,
  int? seed,
  void Function(BackupCheckProgress progress)? onProgress,
}) async {
  if (percent < 0 || percent > 100) {
    throw ArgumentError.value(percent, 'percent', 'Must be 0..100');
  }
  if (concurrency < 1) {
    throw ArgumentError.value(concurrency, 'concurrency', 'Must be >= 1');
  }
  final rawManifest = backup['manifest'];
  if (rawManifest is! Map<String, dynamic>) {
    return BackupCheckResult(
      percent: percent,
      checkedBytes: 0,
      sampleBytes: 0,
      badStores: const <String>[],
      outcomes: const <VaultStoreOutcome>[],
      error: 'No integrity manifest — legacy backup cannot be sampled.',
    );
  }
  final rawStores = rawManifest['stores'];
  if (rawStores is! Map) {
    return BackupCheckResult(
      percent: percent,
      checkedBytes: 0,
      sampleBytes: 0,
      badStores: const <String>[],
      outcomes: const <VaultStoreOutcome>[],
      error: 'Manifest stores are not an object.',
    );
  }
  final malformed = <VaultStoreOutcome>[];
  final candidates = <_CheckEntry>[];
  rawStores.forEach((key, value) {
    final storeKey = key.toString();
    final payload = backup[storeKey];
    if (payload is! String || payload.isEmpty) return;
    if (value is! Map<String, dynamic>) {
      malformed.add(VaultStoreOutcome(
        storeKey: storeKey,
        state: VaultStoreState.corrupt,
        detail: 'Manifest entry is not an object',
      ));
      return;
    }
    final bytes = value['bytes'];
    final digest = value['sha256']?.toString().toLowerCase();
    if (bytes is! num || digest == null || digest.length != 64) {
      malformed.add(VaultStoreOutcome(
        storeKey: storeKey,
        state: VaultStoreState.corrupt,
        detail: 'Manifest entry has no usable digest',
      ));
      return;
    }
    candidates.add(_CheckEntry(
      storeKey: storeKey,
      expectedBytes: bytes.toInt(),
      expectedSha256: digest,
    ));
  });
  final totalBytes =
      candidates.fold<int>(0, (sum, entry) => sum + entry.expectedBytes);
  final targetBytes = (totalBytes * percent / 100).round();
  final shuffled = List<_CheckEntry>.of(candidates)
    ..shuffle(seed == null ? Random() : Random(seed));
  final sample = <_CheckEntry>[];
  var sampleBytes = 0;
  for (final entry in shuffled) {
    if (sampleBytes >= targetBytes) break;
    sample.add(entry);
    sampleBytes += entry.expectedBytes;
  }
  final outcomes = List<VaultStoreOutcome>.of(malformed);
  final badStores =
      malformed.map((outcome) => outcome.storeKey).toList(growable: true);
  var checkedBytes = 0;
  var checkedStores = 0;
  var index = 0;
  Future<void> worker() async {
    while (true) {
      if (index >= sample.length) return;
      final entry = sample[index++];
      final outcome = await _checkOneStore(backup, entry);
      checkedStores++;
      if (outcome.state == VaultStoreState.backedUp) {
        checkedBytes += entry.expectedBytes;
      } else {
        badStores.add(entry.storeKey);
      }
      outcomes.add(outcome);
      onProgress?.call(BackupCheckProgress(
        checkedBytes: checkedBytes,
        sampleBytes: sampleBytes,
        checkedStores: checkedStores,
        totalStores: sample.length,
      ));
    }
  }

  final workerCount = concurrency < sample.length ? concurrency : sample.length;
  final workers = <Future<void>>[];
  for (var i = 0; i < workerCount; i++) {
    workers.add(worker());
  }
  await Future.wait(workers);
  outcomes.sort((a, b) => _storeOrder(a.storeKey) - _storeOrder(b.storeKey));
  badStores.sort((a, b) => _storeOrder(a) - _storeOrder(b));
  return BackupCheckResult(
    percent: percent,
    checkedBytes: checkedBytes,
    sampleBytes: sampleBytes,
    badStores: badStores,
    outcomes: outcomes,
    error: null,
  );
}
