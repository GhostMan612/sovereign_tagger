// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/backup_retention.dart';

BackupSetRecord set(
  String id,
  DateTime createdAt, {
  String plane = 'vault',
  int bytes = 100,
}) =>
    BackupSetRecord(
      id: id,
      createdAt: createdAt,
      plane: plane,
      bytes: bytes,
      path: '/backups/$id.sov2',
    );

void main() {
  group('BackupRetentionPolicy', () {
    test('rejects negative bucket counts', () {
      expect(
        () => BackupRetentionPolicy(
          daily: -1,
          weekly: 0,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 1,
        ),
        throwsArgumentError,
      );
    });

    test('rejects all-zero buckets', () {
      expect(
        () => BackupRetentionPolicy(
          daily: 0,
          weekly: 0,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 1,
        ),
        throwsArgumentError,
      );
    });

    test('rejects keepAtLeast below 1', () {
      expect(
        () => BackupRetentionPolicy(
          daily: 1,
          weekly: 0,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 0,
        ),
        throwsArgumentError,
      );
    });

    test('round-trips through JSON', () {
      final policy = BackupRetentionPolicy(
        daily: 3,
        weekly: 2,
        monthly: 1,
        yearly: 0,
        keepAtLeast: 3,
      );
      final restored =
          BackupRetentionPolicy.fromJson(policy.toJson());
      expect(restored, policy);
      expect(
        () => BackupRetentionPolicy.fromJson(<String, dynamic>{
          'daily': 'three',
          'weekly': 0,
          'monthly': 0,
          'yearly': 0,
          'keep_at_least': 1,
        }),
        throwsFormatException,
      );
    });
  });

  group('selectSetsToPrune', () {
    test('daily keeps newest per day up to the count', () {
      final records = <BackupSetRecord>[
        set('d1-late', DateTime.utc(2026, 12, 8, 18)),
        set('d1-early', DateTime.utc(2026, 12, 8, 9)),
        set('d2', DateTime.utc(2026, 12, 7, 12)),
        set('d3', DateTime.utc(2026, 12, 6, 12)),
        set('d4', DateTime.utc(2026, 12, 5, 12)),
      ];
      final pruned = selectSetsToPrune(
        records,
        BackupRetentionPolicy(
          daily: 2,
          weekly: 0,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 1,
        ),
      );
      expect(
        pruned.map((record) => record.id).toList(),
        <String>['d1-early', 'd3', 'd4'],
      );
    });

    test('weekly keeps newest per ISO week', () {
      // 2026-12-07 is a Monday; 2026-11-30 the Monday before.
      final records = <BackupSetRecord>[
        set('w2-late', DateTime.utc(2026, 12, 8, 18)),
        set('w2-early', DateTime.utc(2026, 12, 7, 9)),
        set('w1', DateTime.utc(2026, 12, 2, 12)),
        set('w0', DateTime.utc(2026, 11, 25, 12)),
      ];
      final pruned = selectSetsToPrune(
        records,
        BackupRetentionPolicy(
          daily: 0,
          weekly: 1,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 1,
        ),
      );
      expect(
        pruned.map((record) => record.id).toList(),
        <String>['w2-early', 'w1', 'w0'],
      );
    });

    test('monthly and yearly buckets union with daily', () {
      final records = <BackupSetRecord>[
        set('dec-2', DateTime.utc(2026, 12, 8, 18)),
        set('dec-1', DateTime.utc(2026, 12, 1, 12)),
        set('nov', DateTime.utc(2026, 11, 15, 12)),
        set('oct', DateTime.utc(2026, 10, 15, 12)),
        set('last-year', DateTime.utc(2025, 6, 15, 12)),
      ];
      final pruned = selectSetsToPrune(
        records,
        BackupRetentionPolicy(
          daily: 1,
          weekly: 0,
          monthly: 2,
          yearly: 1,
          keepAtLeast: 1,
        ),
      );
      // Daily keeps dec-2; monthly keeps dec-2 + nov; yearly keeps
      // dec-2. Pruned: dec-1, oct, last-year.
      expect(
        pruned.map((record) => record.id).toList(),
        <String>['dec-1', 'oct', 'last-year'],
      );
    });

    test('keepAtLeast floor overrides buckets', () {
      final records = <BackupSetRecord>[
        set('a', DateTime.utc(2026, 12, 8, 18)),
        set('b', DateTime.utc(2026, 12, 7, 12)),
        set('c', DateTime.utc(2026, 12, 6, 12)),
        set('d', DateTime.utc(2026, 12, 5, 12)),
      ];
      final pruned = selectSetsToPrune(
        records,
        BackupRetentionPolicy(
          daily: 1,
          weekly: 0,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 3,
        ),
      );
      expect(
        pruned.map((record) => record.id).toList(),
        <String>['d'],
      );
    });

    test('never prunes the only set', () {
      final records = <BackupSetRecord>[
        set('only', DateTime.utc(2026, 12, 8, 18)),
      ];
      expect(
        selectSetsToPrune(
          records,
          BackupRetentionPolicy(
            daily: 1,
            weekly: 0,
            monthly: 0,
            yearly: 0,
            keepAtLeast: 3,
          ),
        ),
        isEmpty,
      );
    });

    test('empty input prunes nothing', () {
      expect(
        selectSetsToPrune(
          <BackupSetRecord>[],
          BackupRetentionPolicy(
            daily: 3,
            weekly: 2,
            monthly: 0,
            yearly: 0,
            keepAtLeast: 3,
          ),
        ),
        isEmpty,
      );
    });

    test('record validation rejects bad ids and sizes', () {
      expect(
        () => set('', DateTime.utc(2026, 12, 8)),
        throwsArgumentError,
      );
      expect(
        () => set('a/b', DateTime.utc(2026, 12, 8)),
        throwsArgumentError,
      );
      expect(
        () => set('a', DateTime.utc(2026, 12, 8), bytes: -1),
        throwsArgumentError,
      );
    });
  });

  group('BackupSetRegistry', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('tagger-retention-');
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test('round-trips add/load/remove and leaves no temp file', () async {
      final registry = BackupSetRegistry(tmp);
      expect(await registry.load(), isEmpty);
      final first = set('s1', DateTime.utc(2026, 12, 8, 18));
      final second = set('s2', DateTime.utc(2026, 12, 7, 12));
      await registry.add(first);
      await registry.add(second);
      expect(await registry.load(), <BackupSetRecord>[first, second]);
      expect(await registry.removeById('s1'), isTrue);
      expect(await registry.removeById('s1'), isFalse);
      expect(await registry.load(), <BackupSetRecord>[second]);
      expect(
        await tmp
            .list()
            .map((entity) => entity.path.split('/').last)
            .toList(),
        <String>[backupSetRegistryFileName],
      );
    });

    test('add replaces a record with the same id', () async {
      final registry = BackupSetRegistry(tmp);
      await registry.add(set('s1', DateTime.utc(2026, 12, 8, 18)));
      await registry.add(
        set('s1', DateTime.utc(2026, 12, 9, 18), bytes: 999),
      );
      final loaded = await registry.load();
      expect(loaded, hasLength(1));
      expect(loaded.single.bytes, 999);
    });

    test('prune removes pruned records from the index only', () async {
      final registry = BackupSetRegistry(tmp);
      await registry.add(set('new', DateTime.utc(2026, 12, 8, 18)));
      await registry.add(set('old', DateTime.utc(2026, 12, 1, 12)));
      final pruned = await registry.prune(
        BackupRetentionPolicy(
          daily: 1,
          weekly: 0,
          monthly: 0,
          yearly: 0,
          keepAtLeast: 1,
        ),
      );
      expect(
        pruned.map((record) => record.id).toList(),
        <String>['old'],
      );
      expect(
        (await registry.load()).map((record) => record.id).toList(),
        <String>['new'],
      );
    });

    test('malformed registry throws instead of silently dropping', () async {
      final file = File('${tmp.path}/$backupSetRegistryFileName');
      await file.writeAsString('{"version": 99, "sets": []}');
      expect(
        () => BackupSetRegistry(tmp).load(),
        throwsFormatException,
      );
      await file.writeAsString('not json at all');
      expect(
        () => BackupSetRegistry(tmp).load(),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
