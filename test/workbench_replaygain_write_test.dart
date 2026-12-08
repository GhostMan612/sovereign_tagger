// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_workbench.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const id3 = MethodChannel('com.sovereign.tagger/id3');
  const testPath = '/tmp/replaygain-gate.mp3';

  setUp(() {
    File(testPath).createSync(recursive: true);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(id3, null);
    try {
      File(testPath).deleteSync();
    } catch (_) {}
  });

  Future<String> writeReplayGainTagsWith(
    Future<dynamic> Function(MethodCall call) handler,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(id3, handler);
    return TabWorkbench.writeReplayGainTags(
      filePath: testPath,
      metadata: const {'REPLAYGAIN_TRACK_GAIN': '-1.00 dB'},
    );
  }

  test('writeTags returning false reports Tag Write Failed, never TAGS WRITTEN',
      () async {
    final line = await writeReplayGainTagsWith((call) async {
      expect(call.method, 'writeTags');
      expect(call.arguments['filePath'], testPath);
      return false;
    });
    expect(line, contains('Tag Write Failed'));
    expect(line, isNot(contains('TAGS WRITTEN')));
  });

  test('writeTags returning true still reports TAGS WRITTEN', () async {
    final line = await writeReplayGainTagsWith((call) async => true);
    expect(line, contains('TAGS WRITTEN ✓'));
    expect(line, isNot(contains('Tag Write Failed')));
  });

  test('writeTags throwing a native TAG_ERROR reports Tag Write Failed',
      () async {
    final line = await writeReplayGainTagsWith((call) async {
      throw PlatformException(
        code: 'TAG_ERROR',
        message: 'jaudiotagger rejected the container',
      );
    });
    expect(line, contains('Tag Write Failed'));
    expect(line, contains('TAG_ERROR'));
    expect(line, isNot(contains('TAGS WRITTEN')));
  });

  test('native status 0 reports TAGS WRITTEN', () async {
    final line = await writeReplayGainTagsWith((call) async => 0);
    expect(line, contains('TAGS WRITTEN ✓'));
    expect(line, isNot(contains('Tag Write Failed')));
  });

  test('native status 1 reports Tag Write Failed, never TAGS WRITTEN',
      () async {
    final line = await writeReplayGainTagsWith((call) async => 1);
    expect(line, contains('Tag Write Failed'));
    expect(line, isNot(contains('TAGS WRITTEN')));
  });

  test('native status 2 reports partial failure, never TAGS WRITTEN',
      () async {
    final line = await writeReplayGainTagsWith((call) async => 2);
    expect(line, contains('Tag Write Failed'));
    expect(line, contains('some fields did not write'));
    expect(line, isNot(contains('TAGS WRITTEN')));
  });

  test('missing file reports not writeable without calling the channel',
      () async {
    var calls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(id3, (call) async {
      calls++;
      return 0;
    });
    final line = await TabWorkbench.writeReplayGainTags(
      filePath: '/tmp/replaygain-gate-missing.mp3',
      metadata: const {'REPLAYGAIN_TRACK_GAIN': '-1.00 dB'},
    );
    expect(calls, 0);
    expect(line, contains('Tag Write Failed'));
    expect(line, contains('not writeable'));
    expect(line, isNot(contains('TAGS WRITTEN')));
  });
}
