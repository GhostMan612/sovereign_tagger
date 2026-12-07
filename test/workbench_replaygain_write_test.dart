// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_workbench.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const id3 = MethodChannel('com.sovereign.tagger/id3');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(id3, null);
  });

  Future<String> writeReplayGainTagsWith(
    Future<dynamic> Function(MethodCall call) handler,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(id3, handler);
    return TabWorkbench.writeReplayGainTags(
      filePath: '/tmp/replaygain-gate.mp3',
      metadata: const {'REPLAYGAIN_TRACK_GAIN': '-1.00 dB'},
    );
  }

  test('writeTags returning false reports Tag Write Failed, never TAGS WRITTEN',
      () async {
    final line = await writeReplayGainTagsWith((call) async {
      expect(call.method, 'writeTags');
      expect(call.arguments['filePath'], '/tmp/replaygain-gate.mp3');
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
}
