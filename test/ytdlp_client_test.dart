// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sovereign_tagger/core/ytdlp_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.sovereign.tagger/ytdlp');
  const client = YtdlpClient();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  group('YtdlpClient.downloadMedia', () {
    test('success reply parses and carries the typed jobId', () async {
      Map<String, dynamic>? recordedArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (MethodCall call) async {
          if (call.method == 'downloadMedia') {
            recordedArgs = (call.arguments as Map).cast<String, dynamic>();
            return '{"status":"success","jobId":"${recordedArgs!['jobId']}"}';
          }
          return null;
        },
      );

      final result = await client.downloadMedia(url: 'https://example.test/watch?v=sample', formatId: 'bestaudio/best', jobId: '1700000000000_123456', optionsJson: '{}');

      expect(result.isSuccess, isTrue);
      expect(result.isCanceled, isFalse);
      expect(result.isError, isFalse);
      expect(result.jobId, '1700000000000_123456');
      expect(recordedArgs!['url'], 'https://example.test/watch?v=sample');
      expect(recordedArgs!['formatId'], 'bestaudio/best');
      expect(recordedArgs!['jobId'], '1700000000000_123456');
    });

    test('canceled reply parses as canceled', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (MethodCall call) async => '{"status":"canceled","jobId":"1700000000000_123456"}',
      );

      final result = await client.downloadMedia(url: 'https://example.test/watch?v=sample', formatId: 'bestaudio/best', jobId: '1700000000000_123456', optionsJson: '{}');

      expect(result.isCanceled, isTrue);
      expect(result.isSuccess, isFalse);
    });

    test('error reply parses with the bridge message', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (MethodCall call) async => '{"status":"error","message":"yt-dlp failed","jobId":"1700000000000_123456"}',
      );

      final result = await client.downloadMedia(url: 'https://example.test/watch?v=sample', formatId: 'bestaudio/best', jobId: '1700000000000_123456', optionsJson: '{}');

      expect(result.isError, isTrue);
      expect(result.message, 'yt-dlp failed');
      expect(result.errorCode, isNull);
    });

    test('typed error reply parses with error code and remedy', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (MethodCall call) async =>
            '{"status":"error","error_code":"bot_wall","message":"Sign in to confirm you are not a bot","remedy":"Import a fresh cookies.txt","retryable":false,"jobId":"1700000000000_123456"}',
      );

      final result = await client.downloadMedia(url: 'https://example.test/watch?v=sample', formatId: 'bestaudio/best', jobId: '1700000000000_123456', optionsJson: '{}');

      expect(result.isError, isTrue);
      expect(result.errorCode, 'bot_wall');
      expect(result.remedy, 'Import a fresh cookies.txt');
    });

    test('malformed reply becomes an error result instead of throwing', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (MethodCall call) async => 'not json at all',
      );

      final result = await client.downloadMedia(url: 'https://example.test/watch?v=sample', formatId: 'bestaudio/best', jobId: '1700000000000_123456', optionsJson: '{}');

      expect(result.isError, isTrue);
      expect(result.message, contains('Unparseable bridge reply'));
    });
  });

  group('YtdlpClient.cancelDownload', () {
    test('sends the typed jobId to the bridge', () async {
      Map<String, dynamic>? recordedArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (MethodCall call) async {
          if (call.method == 'cancelDownload') {
            recordedArgs = (call.arguments as Map).cast<String, dynamic>();
          }
          return null;
        },
      );

      await client.cancelDownload('1700000000000_123456');

      expect(recordedArgs, {'jobId': '1700000000000_123456'});
    });
  });

  group('YtdlpClient.recoverFinishedData', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('ytdlp_recover_test_');
    });

    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test('single file recovers as a finished single download', () async {
      final file = File(p.join(dir.path, '1700000000000_123456_0_sampleid.m4a'));
      await file.writeAsString('sample');

      final data = await YtdlpClient.recoverFinishedData(dir, '1700000000000_123456', 'bestaudio/best', false);

      expect(data, isNotNull);
      expect(data!['filePath'], file.path);
      expect(data['isSplit'], isFalse);
      expect(data['isPlaylist'], isFalse);
      expect((data['notes'] as List).single, contains('recovered from device storage'));
    });

    test('split format recovers video plus companion audio', () async {
      final video = File(p.join(dir.path, '1700000000000_123456_v.mp4'));
      final audio = File(p.join(dir.path, '1700000000000_123456_a.m4a'));
      await video.writeAsString('sample');
      await audio.writeAsString('sample');

      final data = await YtdlpClient.recoverFinishedData(dir, '1700000000000_123456', 'bestvideo+bestaudio', false);

      expect(data, isNotNull);
      expect(data!['filePath'], video.path);
      expect(data['audioPath'], audio.path);
      expect(data['isSplit'], isTrue);
    });

    test('split format with video only still recovers with null audio', () async {
      final video = File(p.join(dir.path, '1700000000000_123456_v.mp4'));
      await video.writeAsString('sample');

      final data = await YtdlpClient.recoverFinishedData(dir, '1700000000000_123456', 'bestvideo+bestaudio', false);

      expect(data, isNotNull);
      expect(data!['filePath'], video.path);
      expect(data['audioPath'], isNull);
    });

    test('split format with no video returns null', () async {
      final audio = File('${dir.path}/1700000000000_123456_a.m4a');
      await audio.writeAsString('sample');

      final data = await YtdlpClient.recoverFinishedData(dir, '1700000000000_123456', 'bestvideo+bestaudio', false);

      expect(data, isNull);
    });

    test('playlist files recover as indexed items in order', () async {
      final second = File(p.join(dir.path, '1700000000000_123456_2_secondid.m4a'));
      final first = File(p.join(dir.path, '1700000000000_123456_1_firstid.m4a'));
      await second.writeAsString('sample');
      await first.writeAsString('sample');

      final data = await YtdlpClient.recoverFinishedData(dir, '1700000000000_123456', 'bestaudio/best', true);

      expect(data, isNotNull);
      expect(data!['isPlaylist'], isTrue);
      expect(data['filePath'], dir.path);
      final items = (data['items'] as List).cast<Map<String, dynamic>>();
      expect(items.map((item) => item['filePath']), [first.path, second.path]);
    });

    test('no job files returns null', () async {
      final other = File('${dir.path}/1700000000001_999999_0_otherid.m4a');
      await other.writeAsString('sample');

      final data = await YtdlpClient.recoverFinishedData(dir, '1700000000000_123456', 'bestaudio/best', false);

      expect(data, isNull);
    });
  });
}
