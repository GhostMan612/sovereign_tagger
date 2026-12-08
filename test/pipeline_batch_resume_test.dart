// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/pipeline_batch_store.dart';

PipelineBatchRecord fixtureRecord({
  required String path,
  String bucket = 'GHOST',
  String filename = 'SAMPLE ANCESTOR A · Test Track 01.flac',
  String log = 'Ready.',
  Map<String, String>? tags,
}) =>
    PipelineBatchRecord.forPersist(
      path: path,
      uri: 'content://review.synthetic/audio/$path',
      filename: filename,
      tags: tags ?? const {'TITLE': 'Test Track 01', 'ARTIST': 'SAMPLE ANCESTOR A'},
      bucket: bucket,
      log: log,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('pipeline_batch_resume_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  group('PipelineBatchStore', () {
    test('load returns empty when no batch file exists', () async {
      final store = PipelineBatchStore(directory: tempDir);
      expect(await store.load(), isEmpty);
    });

    test('save then load round-trips every field', () async {
      final store = PipelineBatchStore(directory: tempDir);
      await store.save([
        fixtureRecord(path: '/synthetic/review/a.flac', tags: const {
          'TITLE': 'Test Track 01',
          'ARTIST': 'SAMPLE ANCESTOR A',
          'ALBUM': 'Test Album',
          'YEAR': '2026',
        }),
      ]);
      final reopened = PipelineBatchStore(directory: tempDir);
      final loaded = await reopened.load();
      expect(loaded, hasLength(1));
      expect(loaded.single.path, '/synthetic/review/a.flac');
      expect(loaded.single.uri, 'content://review.synthetic/audio//synthetic/review/a.flac');
      expect(loaded.single.filename, 'SAMPLE ANCESTOR A · Test Track 01.flac');
      expect(loaded.single.tags['ALBUM'], 'Test Album');
      expect(loaded.single.bucket, 'GHOST');
      expect(loaded.single.log, 'Ready.');
      expect(loaded.single.status, PipelineBatchStatus.pending);
    });

    test('kill/reopen: DONE stays DONE, FAILED stays FAILED, PENDING resumes', () async {
      final store = PipelineBatchStore(directory: tempDir);
      await store.save([
        fixtureRecord(path: '/synthetic/review/done.flac', bucket: 'PROCESSED', log: 'Fixed In Place: SAMPLE ANCESTOR A - Test Track 01 (96%)'),
        fixtureRecord(path: '/synthetic/review/pending.flac', bucket: 'GHOST'),
        fixtureRecord(path: '/synthetic/review/review.flac', bucket: 'REVIEW', log: 'Unsure (42%): SAMPLE ANCESTOR A - Test Track 01. Tap To Review In Forge.'),
        fixtureRecord(path: '/synthetic/review/failed.flac', bucket: 'FAILED', log: 'ERR: Tag write failed'),
      ]);
      final reopened = PipelineBatchStore(directory: tempDir);
      final loaded = await reopened.load();
      expect(loaded, hasLength(4));
      final byPath = {for (final item in loaded) item.path: item};
      expect(byPath['/synthetic/review/done.flac']!.status, PipelineBatchStatus.done);
      expect(byPath['/synthetic/review/pending.flac']!.status, PipelineBatchStatus.pending);
      expect(byPath['/synthetic/review/review.flac']!.status, PipelineBatchStatus.pending);
      expect(byPath['/synthetic/review/failed.flac']!.status, PipelineBatchStatus.failed);
    });

    test('re-save after reopen does not duplicate DONE tracks', () async {
      final store = PipelineBatchStore(directory: tempDir);
      await store.save([
        fixtureRecord(path: '/synthetic/review/done.flac', bucket: 'PROCESSED'),
        fixtureRecord(path: '/synthetic/review/pending.flac', bucket: 'GHOST'),
      ]);
      final reopened = PipelineBatchStore(directory: tempDir);
      final loaded = await reopened.load();
      await reopened.save(loaded);
      final reloaded = await PipelineBatchStore(directory: tempDir).load();
      expect(reloaded, hasLength(2));
      expect(reloaded.where((item) => item.path == '/synthetic/review/done.flac'), hasLength(1));
      expect(reloaded.singleWhere((item) => item.path == '/synthetic/review/done.flac').status, PipelineBatchStatus.done);
    });

    test('forPersist strips ARTWORK_BASE64 so the batch file stays small', () async {
      final store = PipelineBatchStore(directory: tempDir);
      await store.save([
        fixtureRecord(path: '/synthetic/review/art.flac', tags: const {
          'TITLE': 'Test Track 01',
          'ARTIST': 'SAMPLE ANCESTOR A',
          'ARTWORK_BASE64': 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
        }),
      ]);
      final loaded = await PipelineBatchStore(directory: tempDir).load();
      expect(loaded.single.tags.containsKey('ARTWORK_BASE64'), isFalse);
      expect(loaded.single.tags['TITLE'], 'Test Track 01');
    });

    test('corrupt top-level payload loads as empty instead of throwing', () async {
      final file = File('${tempDir.path}/pipeline_batch.json');
      await file.writeAsString('this is not json{{{');
      final store = PipelineBatchStore(directory: tempDir);
      expect(await store.load(), isEmpty);
    });

    test('one unreadable item is skipped, the rest still load', () async {
      final file = File('${tempDir.path}/pipeline_batch.json');
      await file.writeAsString(
        '{"schemaVersion":1,"items":['
        '{"path":"/synthetic/review/good.flac","filename":"good.flac","tags":{},"bucket":"GHOST","log":"Ready."},'
        '{"path":"","filename":"bad.flac","tags":{},"bucket":"GHOST","log":"Ready."}'
        ']}',
      );
      final store = PipelineBatchStore(directory: tempDir);
      final loaded = await store.load();
      expect(loaded, hasLength(1));
      expect(loaded.single.path, '/synthetic/review/good.flac');
    });

    test('clear removes the batch file', () async {
      final store = PipelineBatchStore(directory: tempDir);
      await store.save([fixtureRecord(path: '/synthetic/review/a.flac')]);
      expect(await File('${tempDir.path}/pipeline_batch.json').exists(), isTrue);
      await store.clear();
      expect(await File('${tempDir.path}/pipeline_batch.json').exists(), isFalse);
      expect(await store.load(), isEmpty);
    });

    test('save is atomic: no .part file is left behind', () async {
      final store = PipelineBatchStore(directory: tempDir);
      await store.save([fixtureRecord(path: '/synthetic/review/a.flac')]);
      await store.save([fixtureRecord(path: '/synthetic/review/a.flac', bucket: 'PROCESSED')]);
      expect(await File('${tempDir.path}/pipeline_batch.json.part').exists(), isFalse);
      final loaded = await store.load();
      expect(loaded.single.bucket, 'PROCESSED');
    });
  });
}
