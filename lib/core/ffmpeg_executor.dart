// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';

// Test seam (same pattern as MediaForensics.auditSessionRunner): runs a
// job instead of the native session, so a hung session can be stubbed in
// flutter test where the native FFmpegKit library is absent (no real
// FFmpegSession can be constructed on the host). The stub stands in for the
// native run; it takes the command and resolves when the stubbed run ends.
typedef ExecutorSessionRunner = Future<FFmpegSession> Function(
  String command, {
  void Function(Statistics)? statisticsCallback,
});

class FFmpegExecutor {
  // Wall-clock ceiling for one job (T3-M4 / T6-m3). Longest legitimate
  // on-device jobs (Whisper on long audio, loudnorm two-pass, long video
  // re-encode) run minutes; 10 min bounds a hung session without touching
  // healthy jobs. Per-call `timeout` on execute() overrides this.
  static const Duration defaultWatchdogTimeout = Duration(minutes: 10);
  @visibleForTesting
  static ExecutorSessionRunner? sessionRunner;
  @visibleForTesting
  static void Function()? cancelObserver;
  static final Queue<_Job> _queue = Queue<_Job>();
  static bool _busy = false;
  static bool get isBusy => _busy;
  static FFmpegSession? _currentSession;
  static String? _currentDescription;
  static String? _preparingDescription;
  static final Set<String> _canceledDescriptions = <String>{};
  static Future<void> Function()? beforeExecuteHook;

  static String normalizeCommand(String command) {
    if (command.trimLeft().startsWith('-nostdin')) return command;
    return '-nostdin -hide_banner $command';
  }

  static Future<FFmpegSession> execute(
    String command, {
    int? durationMs,
    void Function(double progress)? onProgress,
    void Function(Statistics)? onStatistics,
    String? description,
    Duration? timeout,
  }) async {
    final completer = Completer<FFmpegSession>();
    _queue.add(_Job(normalizeCommand(command), durationMs, onProgress, onStatistics, description, completer, timeout));
    unawaited(_drain());
    return completer.future;
  }

  static void cancelCurrent({String? description}) {
    if (description != null) {
      final inQueue = _queue.any((job) => job.description == description);
      if (description != _preparingDescription &&
          description != _currentDescription &&
          !inQueue) {
        return;
      }
      _canceledDescriptions.add(description);
      if (_currentDescription == description) {
        cancelObserver?.call();
        _currentSession?.cancel();
      }
    } else {
      cancelObserver?.call();
      _currentSession?.cancel();
    }
  }

  static Future<void> _drain() async {
    if (_busy || _queue.isEmpty) return;
    _busy = true;
    final job = _queue.removeFirst();
    _preparingDescription = job.description;
    try {
      if (job.description != null && _canceledDescriptions.remove(job.description)) {
        if (!job.completer.isCompleted) {
          job.completer.completeError(StateError('FFmpeg task canceled'));
        }
        return;
      }
      final hook = beforeExecuteHook;
      if (hook != null) {
        try {
          await hook();
        } catch (e) {
          debugPrint('FFMPEG_EXECUTOR: beforeExecuteHook failed: $e');
        }
      }
      if (job.description != null && _canceledDescriptions.remove(job.description)) {
        if (!job.completer.isCompleted) {
          job.completer.completeError(StateError('FFmpeg task canceled before session creation'));
        }
        return;
      }
      _preparingDescription = null;
      if (job.description != null && _canceledDescriptions.remove(job.description)) {
        if (!job.completer.isCompleted) {
          job.completer.completeError(StateError('FFmpeg task canceled'));
        }
        return;
      }
      final statisticsCallback = job.onStatistics ??
          (job.durationMs != null && job.onProgress != null
              ? (stats) {
                  final d = job.durationMs!;
                  if (d <= 0) return;
                  final p = (stats.time / d).clamp(0.0, 1.0);
                  job.onProgress!(p);
                }
              : null);
      // Watchdog (T3-M4 / T6-m3): a hung native session must not wedge the
      // serialized queue. On expiry the timer asks the live session to
      // cancel and fails this job with TimeoutException, so _drain moves on.
      // Honest note, modelled on bridge.py _ffmpegkit_exec_full: if the
      // native session ignores cancel, its thread is abandoned, not
      // killed — the Dart future and the queue still drain.
      final timeout = job.timeout ?? defaultWatchdogTimeout;
      final timeoutCompleter = Completer<FFmpegSession>();
      final watchdog = Timer(timeout, () {
        try {
          _currentSession?.cancel();
        } catch (e) {
          debugPrint('FFMPEG_EXECUTOR: watchdog cancel failed: $e');
        }
        if (!timeoutCompleter.isCompleted) {
          timeoutCompleter.completeError(
            TimeoutException(
              'FFmpeg job timed out after ${timeout.inSeconds}s',
              timeout,
            ),
          );
        }
      });
      FFmpegSession? session;
      _currentDescription = job.description;
      try {
        final Future<FFmpegSession> sessionFuture;
        try {
          final runner = sessionRunner;
          if (runner != null) {
            sessionFuture = runner(job.command, statisticsCallback: statisticsCallback);
          } else {
            session = FFmpegSession.create(job.command);
            _currentSession = session;
            sessionFuture = session.executeAsync(statisticsCallback: statisticsCallback);
          }
          final result = await Future.any(<Future<FFmpegSession>>[
            sessionFuture,
            timeoutCompleter.future,
          ]);
          if (!job.completer.isCompleted) job.completer.complete(result);
        } finally {
          watchdog.cancel();
        }
      } finally {
        if (job.description != null) {
          _canceledDescriptions.remove(job.description);
        }
        if (session != null && identical(_currentSession, session)) {
          _currentSession = null;
        }
        if (_currentDescription == job.description) {
          _currentDescription = null;
        }
      }
    } catch (e) {
      if (!job.completer.isCompleted) job.completer.completeError(e);
    } finally {
      if (_preparingDescription == job.description) _preparingDescription = null;
      if (job.description != null) _canceledDescriptions.remove(job.description);
      _busy = false;
      if (_queue.isNotEmpty) unawaited(_drain());
    }
  }

  static Future<String?> probeOutput(FFmpegSession session) async {
    try {
      return session.getOutput();
    } catch (_) {
      return null;
    }
  }
}

class _Job {
  final String command;
  final int? durationMs;
  final void Function(double)? onProgress;
  final void Function(Statistics)? onStatistics;
  final String? description;
  final Completer<FFmpegSession> completer;
  final Duration? timeout;
  _Job(this.command, this.durationMs, this.onProgress, this.onStatistics, this.description, this.completer, this.timeout);
}
