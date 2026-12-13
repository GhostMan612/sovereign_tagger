// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:file_picker_platform_interface/file_picker_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/screens/settings_screen.dart';

base class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile(this.path);

  @override
  final String path;

  @override
  String get name => 'backup.bin';

  @override
  Uri get uri => Uri.file(path);

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => null;

  @override
  Future<int?> length() async => null;

  @override
  Future<Uint8List> readAsBytes() => File(path).readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() => File(path).openRead().map(Uint8List.fromList);
}

class _FakePicker extends FilePickerPlatform {
  _FakePicker(this.file);

  final PlatformFile? file;
  int calls = 0;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    calls++;
    return file;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const ytdlp = MethodChannel('com.sovereign.tagger/ytdlp');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const secrets = MethodChannel('com.sovereign.tagger/secrets');
  late Directory sandbox;
  late _FakePicker picker;
  late File backup;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory.systemTemp.createTempSync('restore_widget_');
    backup = File('${sandbox.path}/backup.bin')..writeAsStringSync('SOV2:K:AAAA:BBBB');
    picker = _FakePicker(_FakePlatformFile(backup.path));
    FilePickerPlatform.instance = picker;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'sdkInt') return 34;
      if (call.method == 'decryptConfig') return '{"version": 999}';
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ytdlp, (call) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, (call) async => sandbox.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(secrets, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ytdlp, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(secrets, null);
    try {
      if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows can hold the picked file open until the test process ends.
    }
  });

  testWidgets('RESTORE ALL drives the picker and reports an unsupported version in the status line', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.text('RESTORE ALL'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('RESTORE ALL'));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
      if (find.textContaining('ERR: Unsupported backup version.').evaluate().isNotEmpty) break;
    }
    expect(picker.calls, 1);
    expect(find.textContaining('ERR: Unsupported backup version.'), findsOneWidget);
  });
}
