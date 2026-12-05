// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/ffmpeg_executor.dart';
import 'package:sovereign_tagger/core/model_lifecycle.dart';
import 'package:sovereign_tagger/core/sentinel_scanner.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';
import 'package:sovereign_tagger/services/ghost_world.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';
import 'package:sovereign_tagger/tabs/tab_workbench.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _embeddings = MethodChannel('com.sovereign.tagger/embeddings');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = SentinelStore.instance;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory sandbox;
  late AppGhostWorld world;

  Future<void> waitForScanEnd() async {
    for (var i = 0; i < 50 && SentinelScanner.shared.isScanning; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(SentinelScanner.shared.isScanning, isFalse);
  }

  setUpAll(() {
    final build = Directory('build')..createSync(recursive: true);
    sandbox = build.createTempSync('sentinel_heavy_op_guard_').absolute;
  });

  setUp(() async {
    messenger.setMockMethodCallHandler(_pathProvider, (call) async {
      switch (call.method) {
        case 'getApplicationDocumentsDirectory':
        case 'getApplicationSupportDirectory':
          return sandbox.path;
        default:
          throw StateError('Unexpected path-provider method ${call.method}');
      }
    });
    messenger.setMockMethodCallHandler(_embeddings, (call) async {
      if (call.method == 'status') return {'loaded': false, 'filesReady': false};
      throw StateError('Unexpected embedding method ${call.method}');
    });
    world = AppGhostWorld(() => throw StateError('Heavy-op guard test needs no context'));
    await store.ensureLoaded();
    SentinelStore.isHeavyOperationActive = null;
    TabWorkbench.processingNotifier.value = false;
    ModelLifecycle.instance.state.value =
        ModelLifecycle.instance.state.value.copyWith(isBusy: false);
    FFmpegExecutor.beforeExecuteHook = null;
  });

  tearDown(() async {
    SentinelScanner.shared.cancel();
    await waitForScanEnd();
    SentinelStore.isHeavyOperationActive = null;
    TabWorkbench.processingNotifier.value = false;
    ModelLifecycle.instance.state.value =
        ModelLifecycle.instance.state.value.copyWith(isBusy: false);
    FFmpegExecutor.beforeExecuteHook = null;
    messenger.setMockMethodCallHandler(_pathProvider, null);
    messenger.setMockMethodCallHandler(_embeddings, null);
  });

  tearDownAll(() {
    if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
  });

  test('guard blocks scan start while a heavy operation is active', () async {
    SentinelStore.isHeavyOperationActive = () => true;

    final blocked = await world.sentinelScanStart();

    expect(blocked, contains('busy right now'));
    expect(SentinelScanner.shared.isScanning, isFalse);
  });

  test('guard allows scan start when idle', () async {
    SentinelStore.isHeavyOperationActive = () => false;

    final blocked = await world.sentinelScanStart();

    expect(blocked, isNull);
    expect(SentinelScanner.shared.isScanning, isTrue);
  });

  test('workbench processing notifier feeds the guard', () async {
    SentinelStore.isHeavyOperationActive = heavyOperationActive;

    TabWorkbench.processingNotifier.value = true;
    expect(await world.sentinelScanStart(), contains('busy right now'));
    expect(SentinelScanner.shared.isScanning, isFalse);

    TabWorkbench.processingNotifier.value = false;
    expect(await world.sentinelScanStart(), isNull);
    expect(SentinelScanner.shared.isScanning, isTrue);
  });

  test('ffmpeg executor busy feeds the guard', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    FFmpegExecutor.beforeExecuteHook = () async {
      started.complete();
      await release.future;
    };
    final work = FFmpegExecutor.execute(
      '-version',
      description: 'audit3_q3_ffmpeg_busy',
    );
    final assertion = expectLater(work, throwsA(isA<StateError>()));
    await started.future;
    expect(FFmpegExecutor.isBusy, isTrue);
    expect(heavyOperationActive(), isTrue);
    FFmpegExecutor.cancelCurrent(description: 'audit3_q3_ffmpeg_busy');
    release.complete();
    await assertion;
    expect(FFmpegExecutor.isBusy, isFalse);
    expect(heavyOperationActive(), isFalse);
  });

  test('model lifecycle busy feeds the guard', () async {
    SentinelStore.isHeavyOperationActive = heavyOperationActive;

    ModelLifecycle.instance.state.value =
        ModelLifecycle.instance.state.value.copyWith(isBusy: true);
    expect(heavyOperationActive(), isTrue);
    expect(await world.sentinelScanStart(), contains('busy right now'));
    expect(SentinelScanner.shared.isScanning, isFalse);

    ModelLifecycle.instance.state.value =
        ModelLifecycle.instance.state.value.copyWith(isBusy: false);
    expect(heavyOperationActive(), isFalse);
    expect(await world.sentinelScanStart(), isNull);
    expect(SentinelScanner.shared.isScanning, isTrue);
  });

  test('guard terms are idle by default', () {
    expect(TabWorkbench.processingNotifier.value, isFalse);
    expect(FFmpegExecutor.isBusy, isFalse);
    expect(ModelLifecycle.instance.state.value.isBusy, isFalse);
    expect(heavyOperationActive(), isFalse);
  });
}
