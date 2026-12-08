// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/backup_status.dart';
import 'package:sovereign_tagger/core/ghost_memory.dart';
import 'package:sovereign_tagger/core/playlists.dart';
import 'package:sovereign_tagger/core/secret_store.dart';
import 'package:sovereign_tagger/core/storage_client.dart';
import 'package:sovereign_tagger/core/vault_backup.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const String vaultRollbackDirName = 'vault_restore_rollback';
const String vaultRollbackJournalName = 'journal.json';

const String _sentinelLabel = 'Sentinel index';
const String _vectorsLabel = 'Vector index';
const String _memoryLabel = 'Play history';
const String _libraryLabel = 'Playlists';

const List<String> restorePrefsKeys = <String>[
  'acr_host',
  'crossfade_duration',
  'gapless_enabled',
  'accent_color',
  'fx_backdrop_enabled',
  'fx_backdrop_intensity',
  'eq15_band_0',
  'eq15_band_1',
  'eq15_band_2',
  'eq15_band_3',
  'eq15_band_4',
  'eq15_band_5',
  'eq15_band_6',
  'eq15_band_7',
  'eq15_band_8',
  'eq15_band_9',
  'eq15_band_10',
  'eq15_band_11',
  'eq15_band_12',
  'eq15_band_13',
  'eq15_band_14',
  'persist_queue',
  'persist_queue_pos',
];

const List<String> restoreSecretKeys = <String>[
  'genius_key',
  'acr_key',
  'acr_secret',
  'hf_token',
];

typedef ReadSecret = Future<String> Function(String key);
typedef WriteSecret = Future<void> Function(String key, String value);
typedef FreeSpaceBytes = Future<int?> Function(String path);

bool isSupportedBackupVersion(Object? version) =>
    version == 1 || version == 2;

int backupFreeSpaceRequiredBytes(int encryptedBytes) => encryptedBytes * 2;

int restoreFreeSpaceRequiredBytes(int payloadBytes) =>
    (payloadBytes * 11 + 4) ~/ 5;

class VaultRollbackSnapshot {
  const VaultRollbackSnapshot({
    required this.storeExports,
    required this.prefsValues,
    required this.secretValues,
  });

  final Map<String, String?> storeExports;
  final Map<String, Object?> prefsValues;
  final Map<String, String> secretValues;
}

class StagedRestoreResult {
  const StagedRestoreResult({
    required this.restored,
    required this.failed,
    required this.rolledBack,
    required this.rollbackErrors,
    required this.journalRetained,
    required this.journalPath,
    required this.warnings,
    this.storeOutcomes = const <VaultStoreOutcome>[],
  });

  final List<String> restored;
  final List<String> failed;
  final bool rolledBack;
  final List<String> rollbackErrors;
  final bool journalRetained;
  final String? journalPath;
  final List<String> warnings;
  final List<VaultStoreOutcome> storeOutcomes;

  bool get succeeded => failed.isEmpty && !rolledBack;
}

Future<String?> _snapshotExport(
  Future<String?> Function() export,
  String store,
) async {
  try {
    return await export();
  } catch (e) {
    throw VaultBackupFailure(store, e);
  }
}

Future<VaultRollbackSnapshot> captureRollbackSnapshot({
  VaultBackupStores? stores,
  required SharedPreferences prefs,
  ReadSecret? readSecret,
}) async {
  final active = stores ?? VaultBackupStores.defaults();
  final read =
      readSecret ?? ((String key) => SecretStore.read(prefs, key));
  final exports = <String, String?>{};
  exports[vaultBackupSentinelKey] =
      await _snapshotExport(active.exportSentinel, _sentinelLabel);
  exports[vaultBackupVectorsKey] =
      await _snapshotExport(active.exportVectors, _vectorsLabel);
  exports[vaultBackupMemoryKey] =
      await _snapshotExport(active.exportMemory, _memoryLabel);
  exports[vaultBackupLibraryKey] =
      await _snapshotExport(active.exportLibrary, _libraryLabel);
  final prefsValues = <String, Object?>{};
  for (final key in restorePrefsKeys) {
    prefsValues[key] = prefs.get(key);
  }
  final secretValues = <String, String>{};
  for (final key in restoreSecretKeys) {
    secretValues[key] = await read(key);
  }
  return VaultRollbackSnapshot(
    storeExports: exports,
    prefsValues: prefsValues,
    secretValues: secretValues,
  );
}

Future<void> _restorePref(
  SharedPreferences prefs,
  String key,
  Object? value,
) async {
  bool ok;
  if (value == null) {
    ok = await prefs.remove(key);
  } else if (value is String) {
    ok = await prefs.setString(key, value);
  } else if (value is double) {
    ok = await prefs.setDouble(key, value);
  } else if (value is int) {
    ok = await prefs.setInt(key, value);
  } else if (value is bool) {
    ok = await prefs.setBool(key, value);
  } else {
    throw FormatException('Unsupported rollback prefs value for $key');
  }
  if (!ok) throw StateError('Failed to restore $key');
}

Future<void> _restoreStore(
  String? exported,
  Future<void> Function(String value) restore,
  Future<void> Function() clear,
  String label,
  List<String> errors,
) async {
  try {
    if (exported != null) {
      await restore(exported);
    } else {
      await clear();
    }
  } catch (e) {
    errors.add('$label: $e');
  }
}

Future<List<String>> restoreRollbackSnapshot(
  VaultRollbackSnapshot snapshot, {
  VaultBackupStores? stores,
  required SharedPreferences prefs,
  WriteSecret? writeSecret,
}) async {
  final active = stores ?? VaultBackupStores.defaults();
  final write = writeSecret ??
      ((String key, String value) async {
        if (value.isEmpty) {
          await SecretStore.delete(prefs, key);
        } else {
          await SecretStore.write(prefs, key, value);
        }
      });
  final errors = <String>[];
  await _restoreStore(
    snapshot.storeExports[vaultBackupSentinelKey],
    active.restoreSentinel,
    active.clearSentinel,
    _sentinelLabel,
    errors,
  );
  await _restoreStore(
    snapshot.storeExports[vaultBackupVectorsKey],
    active.restoreVectors,
    active.clearVectors,
    _vectorsLabel,
    errors,
  );
  await _restoreStore(
    snapshot.storeExports[vaultBackupMemoryKey],
    active.restoreMemory,
    active.clearMemory,
    _memoryLabel,
    errors,
  );
  await _restoreStore(
    snapshot.storeExports[vaultBackupLibraryKey],
    active.restoreLibrary,
    active.clearLibrary,
    _libraryLabel,
    errors,
  );
  for (final entry in snapshot.prefsValues.entries) {
    try {
      await _restorePref(prefs, entry.key, entry.value);
    } catch (e) {
      errors.add('${entry.key}: $e');
    }
  }
  for (final entry in snapshot.secretValues.entries) {
    try {
      await write(entry.key, entry.value);
    } catch (e) {
      errors.add('${entry.key}: $e');
    }
  }
  return errors;
}

List<String> validateRestorePayload(Map<String, dynamic> backup) {
  final errors = <String>[];
  final sentinelJson = backup[vaultBackupSentinelKey];
  if (sentinelJson is String && sentinelJson.isNotEmpty) {
    try {
      final decoded = jsonDecode(sentinelJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Sentinel backup is not an object');
      }
      final migrated = SentinelStore.migratePayload(decoded);
      SentinelStore.parseHits(migrated['hits']);
    } catch (e) {
      errors.add('$_sentinelLabel: $e');
    }
  }
  final vectorBase64 = backup[vaultBackupVectorsKey];
  if (vectorBase64 is String && vectorBase64.isNotEmpty) {
    try {
      GhostVectorIndex.validateIndexBytes(base64Decode(vectorBase64));
    } catch (e) {
      errors.add('$_vectorsLabel: $e');
    }
  }
  final memoryBlob = backup[vaultBackupMemoryKey];
  if (memoryBlob is String && memoryBlob.isNotEmpty) {
    try {
      final decoded = jsonDecode(memoryBlob);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Ghost memory backup is not an object');
      }
      GhostMemory.migrateBlob(decoded);
    } catch (e) {
      errors.add('$_memoryLabel: $e');
    }
  }
  final libraryJson = backup[vaultBackupLibraryKey];
  if (libraryJson is String && libraryJson.isNotEmpty) {
    try {
      final decoded = jsonDecode(libraryJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Playlist backup is not an object');
      }
      final rawVersion = decoded['schemaVersion'];
      if (rawVersion is int && rawVersion > PlaylistStore.schemaVersion) {
        throw const FormatException('Unsupported playlist library schema');
      }
      if (rawVersion != null && rawVersion is! int) {
        throw const FormatException(
            'Playlist library schemaVersion is not an integer');
      }
      final parsedPlaylists =
          ((decoded['playlists'] as List?) ?? const []).whereType<Map>().map(
                (m) => Playlist.fromJson(m.cast<String, dynamic>()),
              ).toList();
      if (parsedPlaylists.length !=
          ((decoded['playlists'] as List?) ?? const []).length) {
        throw const FormatException('Playlist backup has a malformed entry');
      }
      for (final field in <String>['favorites', 'recent']) {
        final raw = decoded[field];
        if (raw != null && raw is! List) {
          throw FormatException('Playlist backup $field is not a list');
        }
      }
    } catch (e) {
      errors.add('$_libraryLabel: $e');
    }
  }
  return errors;
}

Directory rollbackJournalDir(Directory docsDir) =>
    Directory('${docsDir.path}/$vaultRollbackDirName');

File _journalFile(Directory docsDir) =>
    File('${rollbackJournalDir(docsDir).path}/$vaultRollbackJournalName');

Map<String, dynamic> _encodePrefValue(Object? value) {
  if (value == null) return <String, dynamic>{'t': 'x'};
  if (value is String) return <String, dynamic>{'t': 's', 'v': value};
  if (value is double) return <String, dynamic>{'t': 'd', 'v': value};
  if (value is int) return <String, dynamic>{'t': 'i', 'v': value};
  if (value is bool) return <String, dynamic>{'t': 'b', 'v': value};
  throw FormatException(
      'Unsupported rollback prefs value type ${value.runtimeType}');
}

Object? _decodePrefValue(Object? encoded) {
  if (encoded is! Map<String, dynamic>) {
    throw const FormatException('Rollback journal prefs entry is not an object');
  }
  final type = encoded['t'];
  final value = encoded['v'];
  if (type == 'x') return null;
  if (type == 's' && value is String) return value;
  if (type == 'd' && value is num) return value.toDouble();
  if (type == 'i' && value is num) return value.toInt();
  if (type == 'b' && value is bool) return value;
  throw const FormatException('Rollback journal prefs entry has an unsupported type');
}

Future<Directory> writeRollbackJournal(
  VaultRollbackSnapshot snapshot,
  Directory docsDir,
) async {
  final dir = rollbackJournalDir(docsDir);
  await dir.create(recursive: true);
  final encodedPrefs = <String, dynamic>{};
  snapshot.prefsValues.forEach((key, value) {
    encodedPrefs[key] = _encodePrefValue(value);
  });
  final journal = <String, dynamic>{
    'version': 1,
    'createdAt': DateTime.now().toUtc().toIso8601String(),
    'stores': snapshot.storeExports,
    'prefs': encodedPrefs,
  };
  final file = _journalFile(docsDir);
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsString(jsonEncode(journal), flush: true);
  await tmp.rename(file.path);
  return dir;
}

Future<VaultRollbackSnapshot?> readRollbackJournal(Directory docsDir) async {
  final file = _journalFile(docsDir);
  if (!await file.exists()) return null;
  final decoded = jsonDecode(await file.readAsString());
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Rollback journal is not an object');
  }
  if (decoded['version'] != 1) {
    throw const FormatException('Unsupported rollback journal version');
  }
  final rawStores = decoded['stores'];
  if (rawStores is! Map) {
    throw const FormatException('Rollback journal stores are not an object');
  }
  final stores = <String, String?>{};
  rawStores.forEach((key, value) {
    if (value != null && value is! String) {
      throw const FormatException('Rollback journal store entry is not a string');
    }
    stores[key.toString()] = value as String?;
  });
  final rawPrefs = decoded['prefs'];
  if (rawPrefs is! Map) {
    throw const FormatException('Rollback journal prefs are not an object');
  }
  final prefsValues = <String, Object?>{};
  rawPrefs.forEach((key, value) {
    prefsValues[key.toString()] = _decodePrefValue(value);
  });
  return VaultRollbackSnapshot(
    storeExports: stores,
    prefsValues: prefsValues,
    secretValues: <String, String>{},
  );
}

Future<void> deleteRollbackJournal(Directory docsDir) async {
  final dir = rollbackJournalDir(docsDir);
  if (await dir.exists()) await dir.delete(recursive: true);
}

Future<List<String>> recoverRetainedJournal({
  VaultBackupStores? stores,
  required SharedPreferences prefs,
  required Directory docsDir,
}) async {
  final snapshot = await readRollbackJournal(docsDir);
  if (snapshot == null) {
    return <String>['No retained rollback journal found'];
  }
  final errors = await restoreRollbackSnapshot(
    snapshot,
    stores: stores,
    prefs: prefs,
  );
  if (errors.isEmpty) await deleteRollbackJournal(docsDir);
  return errors;
}

class RetainedJournalRecovery {
  const RetainedJournalRecovery({
    required this.journalFound,
    required this.errors,
  });

  final bool journalFound;
  final List<String> errors;

  bool get recovered => journalFound && errors.isEmpty;
}

Future<RetainedJournalRecovery> recoverRetainedJournalIfPresent({
  VaultBackupStores? stores,
  required SharedPreferences prefs,
  required Directory docsDir,
}) async {
  final file =
      File('${rollbackJournalDir(docsDir).path}/$vaultRollbackJournalName');
  if (!await file.exists()) {
    return const RetainedJournalRecovery(
      journalFound: false,
      errors: <String>[],
    );
  }
  try {
    final errors = await recoverRetainedJournal(
      stores: stores,
      prefs: prefs,
      docsDir: docsDir,
    );
    return RetainedJournalRecovery(journalFound: true, errors: errors);
  } catch (e) {
    return RetainedJournalRecovery(
      journalFound: true,
      errors: <String>['$e'],
    );
  }
}

Future<void> _setString(
  SharedPreferences prefs,
  String key,
  String value,
) async {
  if (!await prefs.setString(key, value)) {
    throw StateError('Failed to write $key');
  }
}

Future<void> _setDouble(
  SharedPreferences prefs,
  String key,
  double value,
) async {
  if (!await prefs.setDouble(key, value)) {
    throw StateError('Failed to write $key');
  }
}

Future<void> _setBool(
  SharedPreferences prefs,
  String key,
  bool value,
) async {
  if (!await prefs.setBool(key, value)) {
    throw StateError('Failed to write $key');
  }
}

Future<void> _setInt(
  SharedPreferences prefs,
  String key,
  int value,
) async {
  if (!await prefs.setInt(key, value)) {
    throw StateError('Failed to write $key');
  }
}

double _asDouble(Object? value, double fallback) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  throw const FormatException('Expected a number');
}

int _asInt(Object? value) {
  if (value is num) return value.toInt();
  throw const FormatException('Expected a number');
}

Future<List<String>> _applyBackupPrefs(
  Map<String, dynamic> backup,
  SharedPreferences prefs,
  WriteSecret? writeSecret,
) async {
  final write = writeSecret ??
      ((String key, String value) async {
        if (value.isEmpty) {
          await SecretStore.delete(prefs, key);
        } else {
          await SecretStore.write(prefs, key, value);
        }
      });
  final restored = <String>[];
  final settings = backup['settings'] as Map<String, dynamic>?;
  if (settings != null) {
    if (settings['genius_key'] != null) {
      await write('genius_key', settings['genius_key'].toString());
    }
    await _setString(
        prefs, 'acr_host', settings['acr_host']?.toString() ?? '');
    if (settings['acr_key'] != null) {
      await write('acr_key', settings['acr_key'].toString());
    }
    if (settings['acr_secret'] != null) {
      await write('acr_secret', settings['acr_secret'].toString());
    }
    if (settings['hf_token'] != null) {
      await write('hf_token', settings['hf_token'].toString());
    }
    await _setDouble(
      prefs,
      'crossfade_duration',
      _asDouble(settings['crossfade_duration'], 0.0),
    );
    await _setBool(
      prefs,
      'gapless_enabled',
      settings['gapless_enabled'] is bool
          ? settings['gapless_enabled'] as bool
          : true,
    );
    if (settings['accent_color'] != null) {
      await _setInt(prefs, 'accent_color', _asInt(settings['accent_color']));
    }
    if (settings['fx_backdrop_enabled'] != null) {
      await _setBool(
        prefs,
        'fx_backdrop_enabled',
        settings['fx_backdrop_enabled'] == true,
      );
    }
    if (settings['fx_backdrop_intensity'] is num) {
      await _setDouble(
        prefs,
        'fx_backdrop_intensity',
        (settings['fx_backdrop_intensity'] as num).toDouble(),
      );
    }
    restored.add('Settings');
  }
  final eqPresets = backup['eq_presets'] as Map<String, dynamic>?;
  if (eqPresets != null) {
    for (var i = 0; i < 15; i++) {
      final val = eqPresets['band_$i'];
      if (val != null) {
        if (val is! num) {
          throw const FormatException('EQ band value is not a number');
        }
        await _setDouble(prefs, 'eq15_band_$i', val.toDouble());
      }
    }
    restored.add('EQ');
  }
  final playlists = backup['playlists'] as Map<String, dynamic>?;
  if (playlists != null && playlists['persist_queue'] != null) {
    final queue = Map<String, dynamic>.from(playlists['persist_queue'] as Map);
    await _setString(
      prefs,
      'persist_queue',
      jsonEncode({'paths': queue['paths'] ?? []}),
    );
    await _setString(
      prefs,
      'persist_queue_pos',
      jsonEncode({
        'index': queue['index'] ?? 0,
        'positionMs': queue['positionMs'] ?? 0,
      }),
    );
    restored.add('Queue');
  }
  return restored;
}

Future<StagedRestoreResult> runStagedBackupRestore(
  Map<String, dynamic> backup, {
  required int backupVersion,
  required SharedPreferences prefs,
  VaultBackupStores? stores,
  ReadSecret? readSecret,
  WriteSecret? writeSecret,
  FreeSpaceBytes? freeSpaceBytes,
  Directory? docsDir,
}) async {
  final active = stores ?? VaultBackupStores.defaults();
  if (!isSupportedBackupVersion(backupVersion)) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: <String>['Unsupported backup version: $backupVersion.'],
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: <String>[],
    );
  }
  final docs = docsDir ?? await getApplicationDocumentsDirectory();
  final journalDir = rollbackJournalDir(docs);
  final validationErrors = validateRestorePayload(backup);
  if (validationErrors.isNotEmpty) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: validationErrors,
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: <String>[],
      storeOutcomes: vaultStoreOutcomesFromErrors(validationErrors),
    );
  }
  final warnings = <String>[];
  final manifestCheck = verifyVaultBackupManifest(backup);
  if (manifestCheck.errors.isNotEmpty) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: manifestCheck.errors,
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: warnings,
      storeOutcomes: vaultStoreOutcomesFromErrors(manifestCheck.errors),
    );
  }
  if (manifestCheck.isLegacy) {
    warnings.add(
      'Legacy backup — no integrity manifest; digests not verified.',
    );
  }
  if (backupVersion == 1) {
    warnings.add(
      'Vault stores not included in this backup (v1); settings, EQ, and queue restored only.',
    );
  }
  final freeSpace =
      freeSpaceBytes ?? ((String path) => StorageClient.getFreeSpaceBytes(path: path));
  final payloadBytes = utf8.encode(jsonEncode(backup)).length;
  final requiredBytes = restoreFreeSpaceRequiredBytes(payloadBytes);
  int? availableBytes;
  try {
    availableBytes = await freeSpace(docs.path);
  } catch (e) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: <String>['Free-space check failed: $e'],
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: warnings,
    );
  }
  if (availableBytes == null || availableBytes < requiredBytes) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: <String>[
        'Insufficient free space for restore staging: need $requiredBytes bytes, have ${availableBytes ?? 0}.',
      ],
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: warnings,
    );
  }
  final VaultRollbackSnapshot snapshot;
  try {
    snapshot = await captureRollbackSnapshot(
      stores: active,
      prefs: prefs,
      readSecret: readSecret,
    );
  } catch (e) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: <String>['Snapshot failed: $e'],
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: warnings,
    );
  }
  try {
    await writeRollbackJournal(snapshot, docs);
  } catch (e) {
    return StagedRestoreResult(
      restored: <String>[],
      failed: <String>['Rollback journal failed: $e'],
      rolledBack: false,
      rollbackErrors: <String>[],
      journalRetained: false,
      journalPath: null,
      warnings: warnings,
    );
  }
  final restored = <String>[];
  final failed = <String>[];
  var storeOutcomes = <VaultStoreOutcome>[];
  Object? applyError;
  try {
    restored.addAll(await _applyBackupPrefs(backup, prefs, writeSecret));
    if (backupVersion == 2) {
      final vaultResult =
          await restoreVaultBackupPayload(backup, stores: active);
      restored.addAll(vaultResult.restored);
      failed.addAll(vaultResult.failed);
      storeOutcomes = vaultResult.outcomes;
    }
  } catch (e) {
    applyError = e;
  }
  if (applyError != null || failed.isNotEmpty) {
    if (applyError != null) failed.add('Apply failed: $applyError');
    List<String> rollbackErrors;
    try {
      rollbackErrors = await restoreRollbackSnapshot(
        snapshot,
        stores: active,
        prefs: prefs,
        writeSecret: writeSecret,
      );
    } catch (e) {
      rollbackErrors = <String>['Rollback failed: $e'];
    }
    return StagedRestoreResult(
      restored: <String>[],
      failed: failed,
      rolledBack: true,
      rollbackErrors: rollbackErrors,
      journalRetained: true,
      journalPath: journalDir.path,
      warnings: warnings,
      storeOutcomes: storeOutcomes,
    );
  }
  var journalRetained = false;
  try {
    await deleteRollbackJournal(docs);
  } catch (_) {
    journalRetained = true;
  }
  return StagedRestoreResult(
    restored: restored,
    failed: <String>[],
    rolledBack: false,
    rollbackErrors: <String>[],
    journalRetained: journalRetained,
    journalPath: journalRetained ? journalDir.path : null,
    warnings: warnings,
    storeOutcomes: storeOutcomes,
  );
}
