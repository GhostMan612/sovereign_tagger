// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
// SPDX-FileCopyrightText: 2020 The Calyx Institute
// SPDX-License-Identifier: Apache-2.0
//
// Backup-set retention: parameterized per-plane retention policies
// plus a backup-set registry, adapted from Seedvault
// (seedvault-app/seedvault, Apache-2.0): repo/Pruner.kt (app
// snapshots: keep last N daily + N weekly, keep at least N) and
// storage/.../prune/RetentionManager.kt (file snapshots: daily /
// weekly / monthly / yearly buckets, at least one bucket non-zero,
// enforced after a successful run).
//
// This is the MECHANISM only. Every bucket count and the keep-at-
// least floor are required constructor arguments with no defaults:
// the policy NUMBERS are Glenn's call (D-T2) and are not decided
// here. A policy that keeps nothing (all buckets zero) is rejected,
// mirroring Seedvault's "at least one bucket non-zero" rule.
// Third-party notice: see LICENSES.md section 2.

import 'dart:convert';
import 'dart:io';

/// A retention policy for one backup plane.
///
/// All counts are required: there is no default policy. [daily],
/// [weekly], [monthly] and [yearly] are the number of distinct
/// calendar buckets of each kind to keep (newest record per bucket);
/// [keepAtLeast] is the floor on the total number of sets kept
/// regardless of buckets, mirroring Seedvault's "keep at least 3
/// snapshots" floor in `Pruner.kt`.
class BackupRetentionPolicy {
  BackupRetentionPolicy({
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.yearly,
    required this.keepAtLeast,
  }) {
    if (daily < 0 || weekly < 0 || monthly < 0 || yearly < 0) {
      throw ArgumentError('Bucket counts must be >= 0');
    }
    if (daily == 0 && weekly == 0 && monthly == 0 && yearly == 0) {
      throw ArgumentError(
        'At least one retention bucket must be non-zero',
      );
    }
    if (keepAtLeast < 1) {
      throw ArgumentError.value(
        keepAtLeast,
        'keepAtLeast',
        'Must be >= 1',
      );
    }
  }

  factory BackupRetentionPolicy.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'];
    final weekly = json['weekly'];
    final monthly = json['monthly'];
    final yearly = json['yearly'];
    final keepAtLeast = json['keep_at_least'];
    if (daily is! num ||
        weekly is! num ||
        monthly is! num ||
        yearly is! num ||
        keepAtLeast is! num) {
      throw const FormatException(
        'Backup retention policy has a non-numeric field',
      );
    }
    return BackupRetentionPolicy(
      daily: daily.toInt(),
      weekly: weekly.toInt(),
      monthly: monthly.toInt(),
      yearly: yearly.toInt(),
      keepAtLeast: keepAtLeast.toInt(),
    );
  }

  final int daily;
  final int weekly;
  final int monthly;
  final int yearly;
  final int keepAtLeast;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'daily': daily,
        'weekly': weekly,
        'monthly': monthly,
        'yearly': yearly,
        'keep_at_least': keepAtLeast,
      };

  @override
  bool operator ==(Object other) =>
      other is BackupRetentionPolicy &&
      daily == other.daily &&
      weekly == other.weekly &&
      monthly == other.monthly &&
      yearly == other.yearly &&
      keepAtLeast == other.keepAtLeast;

  @override
  int get hashCode =>
      Object.hash(daily, weekly, monthly, yearly, keepAtLeast);
}

/// One recorded backup set: a single `.sov2` file written by one
/// backup run, identified by [id] (the file handle / restore-set
/// token). [plane] names the backup plane this set belongs to
/// (Tagger has one plane today, `'vault'`; Seedvault ran two planes
/// with two different policies, so the plane is part of the record
/// and a policy applies per plane).
class BackupSetRecord {
  BackupSetRecord({
    required this.id,
    required this.createdAt,
    required this.plane,
    required this.bytes,
    required this.path,
  }) {
    if (id.isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty');
    }
    if (id.contains('/') || id.contains('\\')) {
      throw ArgumentError.value(
        id,
        'id',
        'Must not contain a path separator',
      );
    }
    if (bytes < 0) {
      throw ArgumentError.value(bytes, 'bytes', 'Must be >= 0');
    }
  }

  factory BackupSetRecord.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final createdAt = json['created_at'];
    final plane = json['plane'];
    final bytes = json['bytes'];
    final path = json['path'];
    if (id is! String ||
        createdAt is! String ||
        plane is! String ||
        bytes is! num ||
        path is! String) {
      throw const FormatException('Backup set record has a bad field');
    }
    return BackupSetRecord(
      id: id,
      createdAt: DateTime.parse(createdAt),
      plane: plane,
      bytes: bytes.toInt(),
      path: path,
    );
  }

  final String id;
  final DateTime createdAt;
  final String plane;
  final int bytes;
  final String path;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'created_at': createdAt.toUtc().toIso8601String(),
        'plane': plane,
        'bytes': bytes,
        'path': path,
      };

  @override
  bool operator ==(Object other) =>
      other is BackupSetRecord &&
      id == other.id &&
      createdAt.toUtc() == other.createdAt.toUtc() &&
      plane == other.plane &&
      bytes == other.bytes &&
      path == other.path;

  @override
  int get hashCode => Object.hash(id, createdAt.toUtc(), plane, bytes, path);
}

String _dayKey(DateTime at) {
  final utc = at.toUtc();
  return 'D:${utc.year}-${utc.month}-${utc.day}';
}

String _weekKey(DateTime at) {
  final utc = at.toUtc();
  final day = DateTime.utc(utc.year, utc.month, utc.day);
  final monday = day.subtract(Duration(days: day.weekday - 1));
  return 'W:${monday.year}-${monday.month}-${monday.day}';
}

String _monthKey(DateTime at) {
  final utc = at.toUtc();
  return 'M:${utc.year}-${utc.month}';
}

String _yearKey(DateTime at) {
  return 'Y:${at.toUtc().year}';
}

int _compareNewestFirst(BackupSetRecord a, BackupSetRecord b) {
  final byTime = b.createdAt.compareTo(a.createdAt);
  if (byTime != 0) return byTime;
  return a.id.compareTo(b.id);
}

/// Selects the backup sets a [policy] would delete.
///
/// Pure and deterministic. For each bucket kind, the newest record
/// in each of the N most recent distinct buckets is kept; the union
/// of all kept records survives. Then the [BackupRetentionPolicy.keepAtLeast]
/// floor is enforced: if fewer than that many sets are kept, the
/// newest unkept sets are kept until the floor is met. Everything
/// else is returned, newest-first. A record is never pruned when it
/// is the only set: with one record the floor keeps it.
///
/// Unlike Seedvault's `SnapshotManager`, nothing is silently
/// skipped: every record in [records] is either kept or returned
/// here, and the caller decides what to delete.
List<BackupSetRecord> selectSetsToPrune(
  List<BackupSetRecord> records,
  BackupRetentionPolicy policy,
) {
  final sorted = List<BackupSetRecord>.of(records)..sort(_compareNewestFirst);
  final keep = <String>{};

  void keepNewestPerBucket(String Function(DateTime) keyOf, int count) {
    if (count <= 0) return;
    final seen = <String>{};
    var keptInBucket = 0;
    for (final record in sorted) {
      if (keptInBucket >= count) break;
      final key = keyOf(record.createdAt);
      if (seen.contains(key)) continue;
      seen.add(key);
      keep.add(record.id);
      keptInBucket++;
    }
  }

  keepNewestPerBucket(_dayKey, policy.daily);
  keepNewestPerBucket(_weekKey, policy.weekly);
  keepNewestPerBucket(_monthKey, policy.monthly);
  keepNewestPerBucket(_yearKey, policy.yearly);

  if (keep.length < policy.keepAtLeast) {
    for (final record in sorted) {
      if (keep.length >= policy.keepAtLeast) break;
      keep.add(record.id);
    }
  }

  return sorted.where((record) => !keep.contains(record.id)).toList();
}

const String backupSetRegistryFileName = 'backup_sets.json';
const int backupSetRegistryFormatVersion = 1;

/// Durable index of backup sets for one plane directory.
///
/// The registry is a single JSON file written atomically (temp file
/// + rename, the same pattern as the rollback journal in
/// `vault_rollback.dart`), so a crashed write never leaves a torn
/// index. A malformed file throws [FormatException] instead of being
/// silently dropped: a corrupt registry must surface, not vanish
/// (Seedvault's silent skip of unloadable snapshots is the pitfall
/// this avoids).
///
/// The registry tracks records only. Deleting the actual backup
/// files is the caller's job: [prune] removes records from the
/// index and returns them so the caller can delete each file
/// (for example via `VaultBackend.remove`).
class BackupSetRegistry {
  BackupSetRegistry(this.dir);

  final Directory dir;

  File get _file => File('${dir.path}/$backupSetRegistryFileName');

  Future<List<BackupSetRecord>> load() async {
    final file = _file;
    if (!await file.exists()) return <BackupSetRecord>[];
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup set registry is not an object');
    }
    if (decoded['version'] != backupSetRegistryFormatVersion) {
      throw const FormatException(
        'Unsupported backup set registry version',
      );
    }
    final rawSets = decoded['sets'];
    if (rawSets is! List) {
      throw const FormatException('Backup set registry sets is not a list');
    }
    final records = <BackupSetRecord>[];
    for (final entry in rawSets) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException(
          'Backup set registry entry is not an object',
        );
      }
      records.add(BackupSetRecord.fromJson(entry));
    }
    return records;
  }

  Future<void> save(List<BackupSetRecord> records) async {
    await dir.create(recursive: true);
    final file = _file;
    final tmp = File('${file.path}.tmp');
    final encoded = jsonEncode(<String, dynamic>{
      'version': backupSetRegistryFormatVersion,
      'sets': records.map((record) => record.toJson()).toList(),
    });
    await tmp.writeAsString(encoded, flush: true);
    await tmp.rename(file.path);
  }

  /// Adds [record], replacing any existing record with the same id.
  Future<void> add(BackupSetRecord record) async {
    final records = await load();
    records.removeWhere((existing) => existing.id == record.id);
    records.add(record);
    await save(records);
  }

  /// Removes the record with [id]. Returns true when one was removed.
  Future<bool> removeById(String id) async {
    final records = await load();
    final before = records.length;
    records.removeWhere((existing) => existing.id == id);
    if (records.length == before) return false;
    await save(records);
    return true;
  }

  /// Applies [policy] to the index: removes the pruned records from
  /// the registry and returns them for file deletion. The caller
  /// must delete the files; this method touches the index only.
  Future<List<BackupSetRecord>> prune(BackupRetentionPolicy policy) async {
    final records = await load();
    final pruned = selectSetsToPrune(records, policy);
    if (pruned.isEmpty) return <BackupSetRecord>[];
    final prunedIds = pruned.map((record) => record.id).toSet();
    records.removeWhere((record) => prunedIds.contains(record.id));
    await save(records);
    return pruned;
  }
}
