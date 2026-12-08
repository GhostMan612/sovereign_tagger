// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/tag_io.dart';
import 'package:sovereign_tagger/core/tag_write_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const id3 = MethodChannel('com.sovereign.tagger/id3');
  late Directory tempDir;
  late String testPath;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('tag-write-status-');
    testPath = '${tempDir.path}/probe.mp3';
    File(testPath).writeAsBytesSync(const [0x49, 0x44, 0x33]);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(id3, null);
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('TagWriteResult.fromNative', () {
    test('0 maps to success', () {
      expect(TagWriteResult.fromNative(0).isSuccess, isTrue);
      expect(TagWriteResult.fromNative(0).status, TagWriteStatus.success);
    });

    test('1 maps to refused', () {
      expect(TagWriteResult.fromNative(1).status, TagWriteStatus.refused);
      expect(TagWriteResult.fromNative(1).isSuccess, isFalse);
    });

    test('2 maps to partial', () {
      expect(TagWriteResult.fromNative(2).status, TagWriteStatus.partial);
    });

    test('unknown int maps to refused', () {
      expect(TagWriteResult.fromNative(99).status, TagWriteStatus.refused);
    });

    test('legacy bool true maps to success, false to refused', () {
      expect(TagWriteResult.fromNative(true).isSuccess, isTrue);
      expect(TagWriteResult.fromNative(false).status, TagWriteStatus.refused);
    });

    test('unrecognized value maps to refused', () {
      expect(
        TagWriteResult.fromNative('ok').status,
        TagWriteStatus.refused,
      );
    });

    test('fromError maps to channelError with the message', () {
      final result = TagWriteResult.fromError(
        PlatformException(code: 'TAG_ERROR', message: 'boom'),
      );
      expect(result.status, TagWriteStatus.channelError);
      expect(result.detail, contains('TAG_ERROR'));
    });
  });

  group('TagIO.checkWriteable', () {
    test('existing writeable file passes', () async {
      expect(await TagIO.checkWriteable(testPath), isNull);
    });

    test('missing file is not writeable', () async {
      final reason =
          await TagIO.checkWriteable('${tempDir.path}/missing.mp3');
      expect(reason, contains('does not exist'));
    });

    test('unsupported extension is not writeable', () async {
      final txtPath = '${tempDir.path}/notes.txt';
      File(txtPath).writeAsStringSync('x');
      final reason = await TagIO.checkWriteable(txtPath);
      expect(reason, contains('cannot hold tags'));
    });

    test('a directory in place of the file is not writeable', () async {
      final dirPath = '${tempDir.path}/folder.mp3';
      Directory(dirPath).createSync();
      final reason = await TagIO.checkWriteable(dirPath);
      expect(reason, isNotNull);
      expect(reason, contains('not writeable'));
    });
  });

  group('TagIO.writeWithStatus', () {
    Future<TagWriteResult> writeWith(dynamic canned) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(id3, (call) async {
        expect(call.method, 'writeTags');
        expect(call.arguments['filePath'], testPath);
        if (canned is Exception) throw canned;
        return canned;
      });
      return TagIO.writeWithStatus(testPath, const {'TITLE': 'Probe'});
    }

    test('native 0 is success', () async {
      expect((await writeWith(0)).isSuccess, isTrue);
    });

    test('native 1 is refused', () async {
      expect(
        (await writeWith(1)).status,
        TagWriteStatus.refused,
      );
    });

    test('native 2 is partial', () async {
      expect(
        (await writeWith(2)).status,
        TagWriteStatus.partial,
      );
    });

    test('legacy bool false is refused', () async {
      expect(
        (await writeWith(false)).status,
        TagWriteStatus.refused,
      );
    });

    test('channel throw is channelError', () async {
      final result = await writeWith(
        PlatformException(code: 'TAG_ERROR', message: 'rejected'),
      );
      expect(result.status, TagWriteStatus.channelError);
      expect(result.detail, contains('TAG_ERROR'));
    });

    test('missing file never reaches the channel', () async {
      var calls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(id3, (call) async {
        calls++;
        return 0;
      });
      final result = await TagIO.writeWithStatus(
        '${tempDir.path}/gone.mp3',
        const {'TITLE': 'Probe'},
      );
      expect(result.status, TagWriteStatus.notWriteable);
      expect(calls, 0);
    });

    test('bool write() wrapper follows the status', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(id3, (call) async => 0);
      expect(await TagIO.write(testPath, const {'TITLE': 'Probe'}), isTrue);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(id3, (call) async => 1);
      expect(await TagIO.write(testPath, const {'TITLE': 'Probe'}), isFalse);
    });
  });
}
