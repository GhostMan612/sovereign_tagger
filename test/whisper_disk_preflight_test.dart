// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/whisper_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const storage = MethodChannel('com.sovereign.tagger/storage');
  late Directory sandbox;

  setUp(() {
    sandbox = Directory.systemTemp.createTempSync('whisper_disk_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      pathProvider,
      (call) async => sandbox.path,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      storage,
      (call) async {
        if (call.method == 'getFreeSpaceBytes') return 1024;
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, null);
    if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
  });

  test('refuses to install the Whisper model when free space is under 2x its size', () async {
    await expectLater(
      WhisperModel.ensure(),
      throwsA(predicate((error) => '$error'.contains('Insufficient free space'))),
    );
    final modelDir = Directory('${sandbox.path}/whisper_model');
    expect(modelDir.listSync().whereType<File>(), isEmpty);
  });
}
