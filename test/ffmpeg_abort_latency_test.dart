// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/ffmpeg_executor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    FFmpegExecutor.sessionRunner = null;
    FFmpegExecutor.cancelObserver = null;
  });

  group('FFmpegExecutor in-flight abort latency (T3-M5)', () {
    test('in-flight scoped cancel dispatches within 500 ms, not before', () async {
      final release = Completer<FFmpegSession>();
      final canceledAt = <int>[];
      final stopwatch = Stopwatch()..start();
      FFmpegExecutor.cancelObserver = () {
        if (canceledAt.isEmpty) canceledAt.add(stopwatch.elapsedMilliseconds);
      };
      FFmpegExecutor.sessionRunner =
          (command, {statisticsCallback}) => release.future;

      final job = FFmpegExecutor.execute(
        '-y -i /in.mp4 /out.mp4',
        description: 'abort_latency_regression',
        timeout: const Duration(seconds: 30),
      );
      try {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(canceledAt, isEmpty);
        FFmpegExecutor.cancelCurrent(description: 'abort_latency_regression');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(canceledAt, hasLength(1));
        expect(canceledAt.single, lessThan(500));
      } finally {
        if (!release.isCompleted) {
          release.completeError(StateError('stub run finished'));
        }
      }
      await expectLater(job, throwsA(isA<StateError>()));
      expect(FFmpegExecutor.isBusy, isFalse);
    });

    test('scoped cancel for a different description does not dispatch', () async {
      final release = Completer<FFmpegSession>();
      var observed = 0;
      FFmpegExecutor.cancelObserver = () => observed++;
      FFmpegExecutor.sessionRunner =
          (command, {statisticsCallback}) => release.future;

      final job = FFmpegExecutor.execute(
        '-y -i /in.mp4 /out.mp4',
        description: 'owned_by_this_job',
        timeout: const Duration(seconds: 30),
      );
      try {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        FFmpegExecutor.cancelCurrent(description: 'some_other_job');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(observed, 0);
      } finally {
        if (!release.isCompleted) {
          release.completeError(StateError('stub run finished'));
        }
      }
      await expectLater(job, throwsA(isA<StateError>()));
    });
  });
}
