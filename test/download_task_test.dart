// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/download_task.dart';

DownloadTask _task({
  String id = 'job-1',
  DownloadTaskState state = DownloadTaskState.idle,
  double progress = 0,
  int createdAtMs = 1000,
}) {
  return DownloadTask(
    id: id,
    url: 'https://www.youtube.com/watch?v=tax123',
    formatId: 'bestaudio/best',
    exportMode: 'm4a',
    isVideo: false,
    isPlaylist: false,
    label: 'Taxonomy Track',
    state: state,
    progress: progress,
    createdAtMs: createdAtMs,
    updatedAtMs: createdAtMs,
  );
}

void main() {
  group('ordinals', () {
    test('match Seal V2 (Running 0 through Completed 6)', () {
      expect(DownloadTaskState.running.ordinal, 0);
      expect(DownloadTaskState.readyWithInfo.ordinal, 1);
      expect(DownloadTaskState.fetchingInfo.ordinal, 2);
      expect(DownloadTaskState.idle.ordinal, 3);
      expect(DownloadTaskState.canceled.ordinal, 4);
      expect(DownloadTaskState.error.ordinal, 5);
      expect(DownloadTaskState.completed.ordinal, 6);
    });

    test('scheduler order puts downloads before info fetches', () {
      final ordered = List.of(DownloadTaskState.values)
        ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
      expect(ordered.first, DownloadTaskState.running);
      expect(
        ordered.indexOf(DownloadTaskState.readyWithInfo),
        lessThan(ordered.indexOf(DownloadTaskState.fetchingInfo)),
      );
      expect(
        ordered.indexOf(DownloadTaskState.fetchingInfo),
        lessThan(ordered.indexOf(DownloadTaskState.idle)),
      );
    });

    test('terminal states are canceled, error, completed', () {
      expect(DownloadTaskState.canceled.isTerminal, isTrue);
      expect(DownloadTaskState.error.isTerminal, isTrue);
      expect(DownloadTaskState.completed.isTerminal, isTrue);
      expect(DownloadTaskState.running.isTerminal, isFalse);
      expect(DownloadTaskState.idle.isTerminal, isFalse);
    });

    test('unknown state name throws', () {
      expect(
        () => DownloadTaskState.fromName('flying'),
        throwsFormatException,
      );
    });
  });

  group('restore demotion', () {
    test('fetchingInfo and idle demote to canceled/fetchInfo', () {
      for (final state in [
        DownloadTaskState.fetchingInfo,
        DownloadTaskState.idle,
      ]) {
        final task = _task(state: state, progress: 0.5).demoteForRestore();
        expect(task.state, DownloadTaskState.canceled);
        expect(task.errorAction, DownloadTaskErrorAction.fetchInfo);
      }
    });

    test('running demotes to canceled/download and keeps progress', () {
      final task =
          _task(state: DownloadTaskState.running, progress: 0.42)
              .demoteForRestore();
      expect(task.state, DownloadTaskState.canceled);
      expect(task.errorAction, DownloadTaskErrorAction.download);
      expect(task.progress, 0.42);
    });

    test('readyWithInfo demotes to canceled/download and resets progress',
        () {
      final task = _task(
        state: DownloadTaskState.readyWithInfo,
        progress: 0.9,
      ).demoteForRestore();
      expect(task.state, DownloadTaskState.canceled);
      expect(task.errorAction, DownloadTaskErrorAction.download);
      expect(task.progress, 0);
    });

    test('error, canceled, completed are preserved', () {
      for (final state in [
        DownloadTaskState.error,
        DownloadTaskState.canceled,
        DownloadTaskState.completed,
      ]) {
        final task = _task(state: state, progress: 0.7).demoteForRestore();
        expect(task.state, state);
        expect(task.progress, 0.7);
      }
    });
  });

  group('JSON', () {
    test('round-trip preserves every field', () {
      final task = _task(state: DownloadTaskState.error, progress: 0.33)
        ..error = 'Could not download file'
        ..errorAction = DownloadTaskErrorAction.download;
      final restored = DownloadTask.fromJson(
        jsonDecode(jsonEncode(task.toJson())) as Map<String, dynamic>,
      );
      expect(restored.id, task.id);
      expect(restored.url, task.url);
      expect(restored.formatId, task.formatId);
      expect(restored.exportMode, task.exportMode);
      expect(restored.isVideo, task.isVideo);
      expect(restored.isPlaylist, task.isPlaylist);
      expect(restored.label, task.label);
      expect(restored.state, task.state);
      expect(restored.progress, task.progress);
      expect(restored.error, task.error);
      expect(restored.errorAction, task.errorAction);
      expect(restored.createdAtMs, task.createdAtMs);
      expect(restored.updatedAtMs, task.updatedAtMs);
    });

    test('missing optional fields default cleanly', () {
      final json = _task().toJson()
        ..remove('progress')
        ..remove('error')
        ..remove('errorAction');
      final restored = DownloadTask.fromJson(json);
      expect(restored.progress, 0);
      expect(restored.error, isNull);
      expect(restored.errorAction, isNull);
    });

    test('state persists by name, not ordinal', () {
      expect(_task(state: DownloadTaskState.running).toJson()['state'],
          'running');
    });

    test('missing id, url, formatId, or state throws', () {
      for (final key in ['id', 'url', 'formatId', 'state']) {
        final json = _task().toJson()..remove(key);
        expect(() => DownloadTask.fromJson(json), throwsFormatException,
            reason: key);
      }
    });

    test('unknown state or error action throws', () {
      final badState = _task().toJson()..['state'] = 'flying';
      expect(() => DownloadTask.fromJson(badState), throwsFormatException);
      final badAction = _task().toJson()..['errorAction'] = 'explode';
      expect(() => DownloadTask.fromJson(badAction), throwsFormatException);
    });
  });

  group('store', () {
    late Directory dir;
    late DownloadTaskStore store;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('download-task-test-');
      store = DownloadTaskStore(dir);
    });

    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test('missing file loads as empty, not corrupt', () async {
      final result = await store.load();
      expect(result.tasks, isEmpty);
      expect(result.skipped, 0);
      expect(result.corrupt, isFalse);
    });

    test('save then load round-trips and demotes', () async {
      await store.save([
        _task(id: 'job-run', state: DownloadTaskState.running, progress: 0.5),
        _task(id: 'job-idle', state: DownloadTaskState.idle),
      ]);
      final result = await store.load();
      expect(result.tasks.map((t) => t.id), ['job-run', 'job-idle']);
      // Running sorts before idle, and both demoted to canceled.
      expect(result.tasks.map((t) => t.state),
          [DownloadTaskState.canceled, DownloadTaskState.canceled]);
      expect(result.tasks.first.progress, 0.5);
      expect(result.skipped, 0);
      expect(result.corrupt, isFalse);
    });

    test('completed tasks are not persisted', () async {
      await store.save([
        _task(id: 'job-done', state: DownloadTaskState.completed),
        _task(id: 'job-idle', state: DownloadTaskState.idle),
      ]);
      final result = await store.load();
      expect(result.tasks.map((t) => t.id), ['job-idle']);
    });

    test('corrupt file loads as corrupt and is left in place', () async {
      final file = File('${dir.path}/download_tasks.json');
      await file.writeAsString('{not json');
      final result = await store.load();
      expect(result.tasks, isEmpty);
      expect(result.corrupt, isTrue);
      expect(await file.exists(), isTrue);
      expect(await file.readAsString(), '{not json');
    });

    test('one bad record is skipped, good records survive', () async {
      final file = File('${dir.path}/download_tasks.json');
      await file.writeAsString(jsonEncode({
        'version': 1,
        'tasks': [
          _task(id: 'job-good').toJson(),
          {'id': 'job-bad'},
          _task(id: 'job-good-2').toJson(),
        ],
      }));
      final result = await store.load();
      expect(result.tasks.map((t) => t.id), ['job-good', 'job-good-2']);
      expect(result.skipped, 1);
      expect(result.corrupt, isFalse);
    });

    test('non-list tasks payload is corrupt, not a crash', () async {
      final file = File('${dir.path}/download_tasks.json');
      await file.writeAsString(jsonEncode({'version': 1, 'tasks': 'nope'}));
      final result = await store.load();
      expect(result.tasks, isEmpty);
      expect(result.corrupt, isTrue);
    });

    test('save is atomic: no temp file left behind', () async {
      await store.save([_task()]);
      final names = await dir.list().map((e) => e.path).toList();
      expect(names.any((n) => n.contains('.tmp-')), isFalse);
      expect(names.any((n) => n.endsWith('download_tasks.json')), isTrue);
    });

    test('clear removes the file and load is empty after', () async {
      await store.save([_task()]);
      await store.clear();
      expect(await File('${dir.path}/download_tasks.json').exists(), isFalse);
      final result = await store.load();
      expect(result.tasks, isEmpty);
    });
  });
}
