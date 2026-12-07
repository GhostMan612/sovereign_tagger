// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sovereign_tagger/core/backup_status.dart';
import 'package:sovereign_tagger/core/ghost_memory.dart';
import 'package:sovereign_tagger/core/playlists.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const String vaultBackupSentinelKey = 'sentinel_store';
const String vaultBackupVectorsKey = 'ghost_vectors_b64';
const String vaultBackupMemoryKey = 'ghost_memory';
const String vaultBackupLibraryKey = 'library';

const String _sentinelLabel = 'Sentinel index';
const String _vectorsLabel = 'Vector index';
const String _memoryLabel = 'Play history';
const String _libraryLabel = 'Playlists';

class VaultBackupFailure implements Exception {
  const VaultBackupFailure(
    this.store,
    this.error, [
    this.state = VaultStoreState.unknownError,
  ]);

  final String store;
  final Object error;
  final VaultStoreState state;

  @override
  String toString() =>
      'Vault backup failed at $store [${state.displayName}]: $error';
}

class VaultRestoreResult {
  const VaultRestoreResult({
    required this.restored,
    required this.failed,
    this.outcomes = const <VaultStoreOutcome>[],
  });

  final List<String> restored;
  final List<String> failed;
  final List<VaultStoreOutcome> outcomes;

  bool get hasFailures => failed.isNotEmpty;
}

class VaultBackupStores {
  const VaultBackupStores({
    required this.exportSentinel,
    required this.exportVectors,
    required this.exportMemory,
    required this.exportLibrary,
    required this.restoreSentinel,
    required this.restoreVectors,
    required this.restoreMemory,
    required this.restoreLibrary,
    required this.clearSentinel,
    required this.clearVectors,
    required this.clearMemory,
    required this.clearLibrary,
  });

  factory VaultBackupStores.defaults() => VaultBackupStores(
        exportSentinel: () async {
          await SentinelStore.instance.ensureLoaded();
          return SentinelStore.instance
              .exportHitsJson(SentinelStore.instance.allHits);
        },
        exportVectors: () async {
          final bytes = await GhostVectorIndex.instance.exportIndexBytes();
          return bytes == null ? null : base64Encode(bytes);
        },
        exportMemory: () => GhostMemory.exportBlob(),
        exportLibrary: () async {
          await PlaylistStore.load();
          if (PlaylistStore.loadFailed) {
            throw StateError(
                'Playlist library failed to load: ${PlaylistStore.loadError}');
          }
          return PlaylistStore.exportLibraryJson();
        },
        restoreSentinel: (json) =>
            SentinelStore.instance.restoreSnapshotJson(json),
        restoreVectors: (encoded) async => GhostVectorIndex.instance
            .importIndexBytes(base64Decode(encoded)),
        restoreMemory: (blob) => GhostMemory.importBlob(blob),
        restoreLibrary: (json) => PlaylistStore.importLibraryJson(json),
        clearSentinel: () => SentinelStore.instance.restoreSnapshotJson(
            SentinelStore.instance.exportHitsJson(<SentinelHit>[])),
        clearVectors: () => GhostVectorIndex.instance.clearIndex(),
        clearMemory: () => GhostMemory.forgetAll(),
        clearLibrary: () => PlaylistStore.importLibraryJson(jsonEncode(
            <String, dynamic>{
              'playlists': <dynamic>[],
              'favorites': <dynamic>[],
              'recent': <dynamic>[],
            })),
      );

  final Future<String?> Function() exportSentinel;
  final Future<String?> Function() exportVectors;
  final Future<String?> Function() exportMemory;
  final Future<String?> Function() exportLibrary;
  final Future<void> Function(String json) restoreSentinel;
  final Future<void> Function(String encoded) restoreVectors;
  final Future<void> Function(String blob) restoreMemory;
  final Future<void> Function(String json) restoreLibrary;
  final Future<void> Function() clearSentinel;
  final Future<void> Function() clearVectors;
  final Future<void> Function() clearMemory;
  final Future<void> Function() clearLibrary;

  VaultBackupStores copyWith({
    Future<String?> Function()? exportSentinel,
    Future<String?> Function()? exportVectors,
    Future<String?> Function()? exportMemory,
    Future<String?> Function()? exportLibrary,
    Future<void> Function(String json)? restoreSentinel,
    Future<void> Function(String encoded)? restoreVectors,
    Future<void> Function(String blob)? restoreMemory,
    Future<void> Function(String json)? restoreLibrary,
    Future<void> Function()? clearSentinel,
    Future<void> Function()? clearVectors,
    Future<void> Function()? clearMemory,
    Future<void> Function()? clearLibrary,
  }) {
    return VaultBackupStores(
      exportSentinel: exportSentinel ?? this.exportSentinel,
      exportVectors: exportVectors ?? this.exportVectors,
      exportMemory: exportMemory ?? this.exportMemory,
      exportLibrary: exportLibrary ?? this.exportLibrary,
      restoreSentinel: restoreSentinel ?? this.restoreSentinel,
      restoreVectors: restoreVectors ?? this.restoreVectors,
      restoreMemory: restoreMemory ?? this.restoreMemory,
      restoreLibrary: restoreLibrary ?? this.restoreLibrary,
      clearSentinel: clearSentinel ?? this.clearSentinel,
      clearVectors: clearVectors ?? this.clearVectors,
      clearMemory: clearMemory ?? this.clearMemory,
      clearLibrary: clearLibrary ?? this.clearLibrary,
    );
  }
}

const int vaultBackupManifestFormatVersion = 1;

const List<String> vaultBackupStoreKeys = <String>[
  vaultBackupSentinelKey,
  vaultBackupVectorsKey,
  vaultBackupMemoryKey,
  vaultBackupLibraryKey,
];

Map<String, dynamic> vaultBackupStoreDigest(String value) {
  final bytes = utf8.encode(value);
  return <String, dynamic>{
    'bytes': bytes.length,
    'sha256': sha256.convert(bytes).toString(),
  };
}

Map<String, dynamic> buildVaultBackupManifest(
  Map<String, dynamic> payload, {
  required String appVersion,
  String? createdAt,
}) {
  final stores = <String, dynamic>{};
  for (final key in vaultBackupStoreKeys) {
    final value = payload[key];
    if (value is String && value.isNotEmpty) {
      stores[key] = vaultBackupStoreDigest(value);
    }
  }
  return <String, dynamic>{
    'format_version': vaultBackupManifestFormatVersion,
    'app_version': appVersion,
    'created_at': createdAt ?? DateTime.now().toUtc().toIso8601String(),
    'stores': stores,
  };
}

class VaultManifestVerification {
  const VaultManifestVerification({
    required this.errors,
    required this.isLegacy,
  });

  final List<String> errors;
  final bool isLegacy;
}

VaultManifestVerification verifyVaultBackupManifest(
  Map<String, dynamic> backup,
) {
  final rawManifest = backup['manifest'];
  if (rawManifest == null) {
    return const VaultManifestVerification(errors: <String>[], isLegacy: true);
  }
  if (rawManifest is! Map<String, dynamic>) {
    return const VaultManifestVerification(
      errors: <String>['Manifest is not an object'],
      isLegacy: false,
    );
  }
  final errors = <String>[];
  if (rawManifest['format_version'] != vaultBackupManifestFormatVersion) {
    errors.add(
      'Manifest format version ${rawManifest['format_version']} is not supported',
    );
  }
  final rawStores = rawManifest['stores'];
  if (rawStores is! Map) {
    errors.add('Manifest stores are not an object');
    return VaultManifestVerification(errors: errors, isLegacy: false);
  }
  final manifestStores = <String, Map<String, dynamic>>{};
  rawStores.forEach((key, value) {
    if (value is Map<String, dynamic>) {
      manifestStores[key.toString()] = value;
    } else {
      errors.add('Manifest entry $key is not an object');
    }
  });
  for (final entry in manifestStores.entries) {
    final value = backup[entry.key];
    if (value is! String || value.isEmpty) {
      errors.add('${_vaultStoreLabel(entry.key)} is missing from the backup');
      continue;
    }
    final expected = vaultBackupStoreDigest(value);
    if (entry.value['bytes'] != expected['bytes'] ||
        (entry.value['sha256']?.toString().toLowerCase() !=
            (expected['sha256'] as String))) {
      errors.add('${_vaultStoreLabel(entry.key)} digest mismatch');
    }
  }
  for (final key in vaultBackupStoreKeys) {
    final value = backup[key];
    if (value is String &&
        value.isNotEmpty &&
        !manifestStores.containsKey(key)) {
      errors.add('${_vaultStoreLabel(key)} is not in the manifest');
    }
  }
  return VaultManifestVerification(errors: errors, isLegacy: false);
}

String vaultBackupStoreLabel(String key) {
  switch (key) {
    case vaultBackupSentinelKey:
      return _sentinelLabel;
    case vaultBackupVectorsKey:
      return _vectorsLabel;
    case vaultBackupMemoryKey:
      return _memoryLabel;
    case vaultBackupLibraryKey:
      return _libraryLabel;
    default:
      return key;
  }
}

String _vaultStoreLabel(String key) => vaultBackupStoreLabel(key);

Future<String?> _exportOrThrow(
  Future<String?> Function() export,
  String store,
) async {
  try {
    return await export();
  } catch (e) {
    throw VaultBackupFailure(store, e, classifyVaultStoreError(e));
  }
}

Future<Map<String, dynamic>> buildVaultBackupPayload({
  VaultBackupStores? stores,
}) async {
  final active = stores ?? VaultBackupStores.defaults();
  final payload = <String, dynamic>{};
  final sentinel =
      await _exportOrThrow(active.exportSentinel, _sentinelLabel);
  if (sentinel != null) {
    payload[vaultBackupSentinelKey] = sentinel;
  }
  final vectors = await _exportOrThrow(active.exportVectors, _vectorsLabel);
  if (vectors != null) {
    payload[vaultBackupVectorsKey] = vectors;
  }
  final memory = await _exportOrThrow(active.exportMemory, _memoryLabel);
  if (memory != null) {
    payload[vaultBackupMemoryKey] = memory;
  }
  final library = await _exportOrThrow(active.exportLibrary, _libraryLabel);
  if (library != null) {
    payload[vaultBackupLibraryKey] = library;
  }
  return payload;
}

Future<void> _restoreOneStore(
  Object? payload,
  Future<void> Function(String value) restore,
  String storeKey,
  List<String> restored,
  List<String> failed,
  List<VaultStoreOutcome> outcomes,
) async {
  if (payload == null || (payload is String && payload.isEmpty)) {
    outcomes.add(VaultStoreOutcome(
      storeKey: storeKey,
      state: VaultStoreState.empty,
    ));
    return;
  }
  if (payload is! String) {
    failed.add(
      '${vaultBackupStoreLabel(storeKey)}: Store payload is not a string',
    );
    outcomes.add(VaultStoreOutcome(
      storeKey: storeKey,
      state: VaultStoreState.corrupt,
      detail: 'Store payload is not a string',
    ));
    return;
  }
  try {
    await restore(payload);
    restored.add(vaultBackupStoreLabel(storeKey));
    outcomes.add(VaultStoreOutcome(
      storeKey: storeKey,
      state: VaultStoreState.backedUp,
    ));
  } catch (e) {
    failed.add('${vaultBackupStoreLabel(storeKey)}: $e');
    outcomes.add(VaultStoreOutcome(
      storeKey: storeKey,
      state: classifyVaultStoreError(e),
      detail: e.toString(),
    ));
  }
}

Future<VaultRestoreResult> restoreVaultBackupPayload(
  Map<String, dynamic> backup, {
  VaultBackupStores? stores,
}) async {
  final active = stores ?? VaultBackupStores.defaults();
  final restored = <String>[];
  final failed = <String>[];
  final outcomes = <VaultStoreOutcome>[];
  await _restoreOneStore(
    backup[vaultBackupSentinelKey],
    active.restoreSentinel,
    vaultBackupSentinelKey,
    restored,
    failed,
    outcomes,
  );
  await _restoreOneStore(
    backup[vaultBackupVectorsKey],
    active.restoreVectors,
    vaultBackupVectorsKey,
    restored,
    failed,
    outcomes,
  );
  await _restoreOneStore(
    backup[vaultBackupMemoryKey],
    active.restoreMemory,
    vaultBackupMemoryKey,
    restored,
    failed,
    outcomes,
  );
  await _restoreOneStore(
    backup[vaultBackupLibraryKey],
    active.restoreLibrary,
    vaultBackupLibraryKey,
    restored,
    failed,
    outcomes,
  );
  return VaultRestoreResult(
    restored: restored,
    failed: failed,
    outcomes: outcomes,
  );
}
