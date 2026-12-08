// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/transcription_job.dart';

void main() {
  group('newTranscriptionJobId', () {
    test('ids are unique and carry the voice_whisper_ prefix', () {
      final ids = {for (var i = 0; i < 100; i++) newTranscriptionJobId()};
      expect(ids.length, 100);
      for (final id in ids) {
        expect(id, startsWith('voice_whisper_'));
      }
    });
  });

  group('statisticsProgressMs', () {
    test('maps Statistics time onto 0.0-1.0 by wav duration', () {
      expect(statisticsProgressMs(0, 60000), 0.0);
      expect(statisticsProgressMs(15000, 60000), 0.25);
      expect(statisticsProgressMs(30000, 60000), 0.5);
      expect(statisticsProgressMs(60000, 60000), 1.0);
    });

    test('clamps past the end and guards degenerate durations', () {
      expect(statisticsProgressMs(90000, 60000), 1.0);
      expect(statisticsProgressMs(30000, 0), 0.0);
      expect(statisticsProgressMs(30000, -1), 0.0);
      expect(statisticsProgressMs(-100, 60000), 0.0);
    });
  });

  group('TranscriptionJob', () {
    test('progress is monotonic and the stream only emits increases', () async {
      var cancelCalls = 0;
      final job = TranscriptionJob('voice_whisper_test', onCancel: () => cancelCalls++);
      final seen = <double>[];
      final sub = job.progressStream.listen(seen.add);
      job.emitProgress(0.25);
      job.emitProgress(0.1);
      job.emitProgress(0.5);
      job.emitProgress(0.5);
      job.emitProgress(1.0);
      await Future<void>.delayed(Duration.zero);
      expect(job.progress, 1.0);
      expect(seen, <double>[0.25, 0.5, 1.0]);
      expect(cancelCalls, 0);
      job.complete('done');
      await sub.cancel();
    });

    test('complete settles the result and forces progress to 1.0', () async {
      final job = TranscriptionJob('voice_whisper_test', onCancel: () {});
      final seen = <double>[];
      final sub = job.progressStream.listen(seen.add);
      job.emitProgress(0.4);
      job.complete('hello world');
      await expectLater(job.result, completion('hello world'));
      expect(job.progress, 1.0);
      await Future<void>.delayed(Duration.zero);
      expect(seen, <double>[0.4, 1.0]);
      await sub.cancel();
    });

    test('cancel invokes onCancel once and marks the job cancelled', () {
      var cancelCalls = 0;
      final job = TranscriptionJob('voice_whisper_test', onCancel: () => cancelCalls++);
      expect(job.isCancelled, isFalse);
      job.cancel();
      job.cancel();
      expect(job.isCancelled, isTrue);
      expect(cancelCalls, 1);
    });

    test('complete after cancel is ignored; the run path owns the error', () async {
      var cancelCalls = 0;
      final job = TranscriptionJob('voice_whisper_test', onCancel: () => cancelCalls++);
      job.cancel();
      job.complete('must not win');
      job.completeError(StateError('Transcription job voice_whisper_test canceled'));
      await expectLater(
        job.result,
        throwsA(isA<StateError>().having((e) => e.message, 'message', contains('canceled'))),
      );
      expect(cancelCalls, 1);
    });

    test('completeError settles the result and closes the progress stream', () async {
      final job = TranscriptionJob('voice_whisper_test', onCancel: () {});
      var closed = false;
      final sub = job.progressStream.listen(null, onDone: () => closed = true);
      job.emitProgress(0.3);
      job.completeError(StateError('whisper filter returned 1'));
      await expectLater(job.result, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      expect(closed, isTrue);
      expect(job.progress, 0.3);
      await sub.cancel();
    });

    test('cancelling one job leaves a second job untouched', () async {
      var cancelA = 0;
      var cancelB = 0;
      final jobA = TranscriptionJob(newTranscriptionJobId(), onCancel: () => cancelA++);
      final jobB = TranscriptionJob(newTranscriptionJobId(), onCancel: () => cancelB++);
      expect(jobA.jobId, isNot(jobB.jobId));
      jobA.cancel();
      expect(jobA.isCancelled, isTrue);
      expect(jobB.isCancelled, isFalse);
      expect(cancelA, 1);
      expect(cancelB, 0);
      jobB.complete('second job result');
      await expectLater(jobB.result, completion('second job result'));
      jobA.completeError(StateError('Transcription job ${jobA.jobId} canceled'));
      await expectLater(jobA.result, throwsStateError);
    });
  });
}
