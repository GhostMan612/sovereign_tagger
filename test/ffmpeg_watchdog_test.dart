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
  });

  group('FFmpegExecutor watchdog (T3-M4 / T6-m3)', () {
    test('default watchdog timeout is 10 minutes', () {
      expect(
        FFmpegExecutor.defaultWatchdogTimeout,
        equals(const Duration(minutes: 10)),
      );
    });

    test('hung session completes with TimeoutException within the watchdog window', () async {
      // Stubbed run that never resolves: no real FFmpegSession can exist on
      // the host (native FFmpegKit library absent), so the stub stands in
      // for a hung native session.
      FFmpegExecutor.sessionRunner =
          (command, {statisticsCallback}) => Completer<FFmpegSession>().future;

      final stopwatch = Stopwatch()..start();
      await expectLater(
        FFmpegExecutor.execute(
          '-y -i /in.mp4 /out.mp4',
          timeout: const Duration(milliseconds: 200),
        ),
        throwsA(isA<TimeoutException>()),
      );
      stopwatch.stop();
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('queue drains after a timeout and the next job runs', () async {
      var runs = 0;
      FFmpegExecutor.sessionRunner = (command, {statisticsCallback}) {
        runs++;
        if (runs == 1) return Completer<FFmpegSession>().future;
        // Second run finishes at once. It cannot return a real session on
        // the host, so it resolves with a sentinel error; the point under
        // test is that the queue reached it at all after the timeout.
        return Future<FFmpegSession>.error(StateError('stub run finished'));
      };

      final hung = FFmpegExecutor.execute(
        '-y -i /in1.mp4 /out1.mp4',
        timeout: const Duration(milliseconds: 200),
      );
      final next = FFmpegExecutor.execute('-y -i /in2.mp4 /out2.mp4');

      await expectLater(hung, throwsA(isA<TimeoutException>()));
      await expectLater(next, throwsA(isA<StateError>()));
      expect(runs, equals(2));
    });

    test('job finishing before the timeout is not failed by the watchdog', () async {
      FFmpegExecutor.sessionRunner = (command, {statisticsCallback}) =>
          Future<FFmpegSession>.error(StateError('stub run finished'));

      final stopwatch = Stopwatch()..start();
      await expectLater(
        FFmpegExecutor.execute(
          '-y -i /in.mp4 /out.mp4',
          timeout: const Duration(seconds: 30),
        ),
        throwsA(isA<StateError>()),
      );
      stopwatch.stop();
      // Resolved in milliseconds, not at the 30 s watchdog boundary, and
      // with the stub's own error — not a TimeoutException.
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
    });
  });
}
