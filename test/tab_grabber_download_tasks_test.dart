// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_grabber.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ytdlpChannel = MethodChannel('com.sovereign.tagger/ytdlp');
  const ytdlpEventsChannel = MethodChannel('com.sovereign.tagger/ytdlp_events');
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  late Directory supportDir;
  var downloadMediaResult = '{"status":"success","jobId":"job-1"}';
  var downloadMediaCalls = 0;
  String? lastJobId;

  void installMocks() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      pathProviderChannel,
      (MethodCall call) async {
        if (call.method == 'getApplicationSupportDirectory') return supportDir.path;
        return null;
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      ytdlpChannel,
      (MethodCall call) async {
        switch (call.method) {
          case 'getCapabilities':
            return '{"ffmpeg":true}';
          case 'identifyUrl':
            return '{"status":"success","site":"TEST"}';
          case 'downloadMedia':
            downloadMediaCalls++;
            final args = (call.arguments as Map).cast<String, dynamic>();
            lastJobId = args['jobId']?.toString();
            return downloadMediaResult.replaceAll('job-1', lastJobId ?? 'job-1');
          default:
            return null;
        }
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      ytdlpEventsChannel,
      (MethodCall call) async => null,
    );
  }

  void clearMocks() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ytdlpChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProviderChannel, null);
  }

  File queueFile() => File('${supportDir.path}/download_tasks.json');

  String? readQueueRaw() => queueFile().existsSync() ? queueFile().readAsStringSync() : null;

  List<Map<String, dynamic>> readQueueTasks() {
    final raw = readQueueRaw();
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return (decoded['tasks'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> flushRounds(WidgetTester tester, [int rounds = 6]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }
  }

  Future<void> flushUntil(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 40; i++) {
      if (done()) return;
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }
  }

  Future<void> pumpGrabber(WidgetTester tester) async {
    installMocks();
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TabGrabber())));
    await tester.pump();
    await tester.pump();
    await flushRounds(tester);
  }

  Future<void> drainTimers(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
  }

  Future<void> seedQueue(WidgetTester tester, List<Map<String, dynamic>> tasks) async {
    await tester.runAsync(() => queueFile().writeAsString(jsonEncode({'version': 1, 'tasks': tasks})));
  }

  Future<void> startMaxAudioDownload(WidgetTester tester) async {
    await tester.enterText(find.byKey(const ValueKey('grabber_link_field')), 'https://example.test/watch?v=sample');
    await tester.ensureVisible(find.byKey(const ValueKey('grabber_max_audio')));
    await tester.tap(find.byKey(const ValueKey('grabber_max_audio')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  Future<void> sendYtdlpEvent(WidgetTester tester, Map<String, dynamic> event) async {
    const codec = StandardMethodCodec();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'com.sovereign.tagger/ytdlp_events',
      codec.encodeSuccessEnvelope(jsonEncode(event)),
      (_) {},
    );
    await tester.pump();
    await tester.pump();
  }

  setUp(() async {
    supportDir = await Directory.systemTemp.createTemp('grabber-tasks-');
    downloadMediaResult = '{"status":"success","jobId":"job-1"}';
    downloadMediaCalls = 0;
    lastJobId = null;
  });

  tearDown(() async {
    clearMocks();
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  testWidgets('starting a download persists a fetchingInfo task', (tester) async {
    await pumpGrabber(tester);
    await startMaxAudioDownload(tester);
    await flushUntil(tester, () => readQueueTasks().length == 1);

    expect(downloadMediaCalls, 1);
    final tasks = readQueueTasks();
    expect(tasks.length, 1);
    expect(tasks.first['url'], 'https://example.test/watch?v=sample');
    expect(tasks.first['state'], 'fetchingInfo');
    expect(tasks.first['formatId'], 'bestaudio[ext=m4a]/bestaudio/best');
    expect(tasks.first['exportMode'], 'm4a');
    expect(tasks.first['isVideo'], false);
    await drainTimers(tester);
  });

  testWidgets('progress event moves the task to running and keeps progress', (tester) async {
    await pumpGrabber(tester);
    await startMaxAudioDownload(tester);

    await sendYtdlpEvent(tester, {
      'jobId': lastJobId,
      'status': 'downloading',
      'percent': 0.4,
      'speed': 1048576,
      'stage': 'audio',
    });
    await flushUntil(tester, () => readQueueTasks().length == 1 && readQueueTasks().first['state'] == 'running');

    final tasks = readQueueTasks();
    expect(tasks.length, 1);
    expect(tasks.first['state'], 'running');
    expect(tasks.first['progress'], 0.4);
    await drainTimers(tester);
  });

  testWidgets('failed download persists an error task', (tester) async {
    downloadMediaResult = '{"status":"error","jobId":"job-1","message":"boom"}';
    await pumpGrabber(tester);
    await startMaxAudioDownload(tester);
    await flushUntil(tester, () => readQueueTasks().length == 1 && readQueueTasks().first['state'] == 'error');

    expect(find.textContaining('ERR: boom'), findsOneWidget);
    final tasks = readQueueTasks();
    expect(tasks.length, 1);
    expect(tasks.first['state'], 'error');
    expect((tasks.first['error'] as String).contains('boom'), isTrue);
    expect(tasks.first['errorAction'], 'download');
    await drainTimers(tester);
  });

  testWidgets('canceled download drops the task from the queue', (tester) async {
    downloadMediaResult = '{"status":"canceled","jobId":"job-1"}';
    await pumpGrabber(tester);
    await startMaxAudioDownload(tester);
    await flushUntil(tester, () => readQueueRaw() != null && readQueueTasks().isEmpty);

    expect(find.textContaining('Download Canceled'), findsOneWidget);
    expect(readQueueTasks(), isEmpty);
    await drainTimers(tester);
  });

  testWidgets('interrupted tasks restore on startup and can be dismissed', (tester) async {
    await seedQueue(tester, [
      {
        'id': 'restored-1',
        'url': 'https://example.test/watch?v=interrupted',
        'formatId': 'bestaudio/best',
        'exportMode': 'm4a',
        'isVideo': false,
        'isPlaylist': false,
        'label': 'Interrupted Track',
        'state': 'running',
        'progress': 0.4,
        'createdAtMs': 1700000000000,
        'updatedAtMs': 1700000001000,
      },
    ]);
    await pumpGrabber(tester);
    await flushUntil(tester, () => find.textContaining('UNFINISHED DOWNLOADS').evaluate().isNotEmpty);

    expect(find.textContaining('UNFINISHED DOWNLOADS'), findsOneWidget);
    expect(find.text('Interrupted Track'), findsOneWidget);
    expect(find.textContaining('CANCELED'), findsOneWidget);
    expect(find.textContaining('Interrupted mid-download'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('restored_dismiss_restored-1')));
    await tester.tap(find.byKey(const ValueKey('restored_dismiss_restored-1')));
    await tester.pump();
    await flushUntil(tester, () => readQueueRaw() != null && readQueueTasks().isEmpty);

    expect(find.text('Interrupted Track'), findsNothing);
    expect(readQueueTasks(), isEmpty);
  });

  testWidgets('retry starts a fresh download for the restored task', (tester) async {
    await seedQueue(tester, [
      {
        'id': 'restored-2',
        'url': 'https://example.test/watch?v=retry-me',
        'formatId': 'bestaudio/best',
        'exportMode': 'mp3',
        'isVideo': false,
        'isPlaylist': false,
        'label': 'Retry Me',
        'state': 'fetchingInfo',
        'progress': 0,
        'createdAtMs': 1700000000000,
        'updatedAtMs': 1700000001000,
      },
    ]);
    await pumpGrabber(tester);
    await flushUntil(tester, () => find.textContaining('UNFINISHED DOWNLOADS').evaluate().isNotEmpty);
    expect(find.text('Retry Me'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('restored_retry_restored-2')));
    await tester.tap(find.byKey(const ValueKey('restored_retry_restored-2')));
    await tester.pump();
    await tester.pump();
    await flushUntil(tester, () => readQueueTasks().length == 1 && readQueueTasks().first['id'] != 'restored-2');

    expect(downloadMediaCalls, 1);
    expect(find.byKey(const ValueKey('restored_task_restored-2')), findsNothing);
    expect(find.text('Retry Me'), findsOneWidget);
    final tasks = readQueueTasks();
    expect(tasks.length, 1);
    expect(tasks.first['url'], 'https://example.test/watch?v=retry-me');
    expect(tasks.first['state'], 'fetchingInfo');
    expect(tasks.first['exportMode'], 'mp3');
    expect(tasks.first['id'], isNot('restored-2'));
    await drainTimers(tester);
  });
}
