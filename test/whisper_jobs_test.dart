// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/ffmpeg_executor.dart';
import 'package:sovereign_tagger/core/speech_to_text.dart';
import 'package:sovereign_tagger/core/whisper_model.dart';

final Matcher isJobCanceled =
    isA<StateError>().having((e) => e.message, 'message', contains('canceled'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  late Directory sandbox;

  setUp(() async {
    sandbox = Directory.systemTemp.createTempSync('whisper_jobs_test_');
    final fixture = List<int>.generate(4096, (i) => i % 251);
    WhisperModel.expectedBytesForTest = fixture.length;
    WhisperModel.expectedSha256ForTest = sha256.convert(fixture).toString();
    final modelDir = Directory('${sandbox.path}/whisper_model')..createSync(recursive: true);
    await File('${modelDir.path}/${WhisperModel.fileName}').writeAsBytes(fixture);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return sandbox.path;
      throw StateError('Unexpected path-provider method ${call.method}');
    });
  });

  tearDown(() async {
    FFmpegExecutor.beforeExecuteHook = null;
    WhisperModel.expectedBytesForTest = null;
    WhisperModel.expectedSha256ForTest = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  group('WhisperFfmpegEngine.startTranscription', () {
    test('cancel-before-start errors the job future', () async {
      final engine = WhisperFfmpegEngine();
      final job = engine.startTranscription(
        '${sandbox.path}/voice.wav',
        durationMs: 60000,
      );
      job.cancel();
      await expectLater(job.result, throwsA(isJobCanceled));
      expect(job.isCancelled, isTrue);
    });

    test('cancel-mid-run via the executor hook errors the job future',
        timeout: const Timeout(Duration(seconds: 15)), () async {
      final engine = WhisperFfmpegEngine();
      final job = engine.startTranscription(
        '${sandbox.path}/voice.wav',
        durationMs: 60000,
      );
      FFmpegExecutor.beforeExecuteHook = () async {
        job.cancel();
      };
      await expectLater(job.result, throwsA(isJobCanceled));
      expect(job.isCancelled, isTrue);
    });

    test('cancelling the first queued job leaves the second job running',
        timeout: const Timeout(Duration(seconds: 15)), () async {
      final engine = WhisperFfmpegEngine();
      final enteredHook = Completer<void>();
      final releaseFirst = Completer<void>();
      var hookCalls = 0;
      FFmpegExecutor.beforeExecuteHook = () async {
        hookCalls++;
        if (hookCalls == 1) {
          enteredHook.complete();
          await releaseFirst.future;
        }
      };
      final jobA = engine.startTranscription(
        '${sandbox.path}/voice.wav',
        durationMs: 60000,
      );
      final jobB = engine.startTranscription(
        '${sandbox.path}/voice.wav',
        durationMs: 60000,
      );
      expect(jobA.jobId, isNot(jobB.jobId));
      await enteredHook.future;
      jobA.cancel();
      releaseFirst.complete();
      await expectLater(jobA.result, throwsA(isJobCanceled));
      await expectLater(
        jobB.result,
        throwsA(predicate<Object>(
          (e) => !(e is StateError && e.message.contains('canceled')),
        )),
      );
      expect(hookCalls, 2);
      expect(jobB.isCancelled, isFalse);
    });
  });
}
