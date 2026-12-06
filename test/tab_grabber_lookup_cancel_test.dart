// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_grabber.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ytdlpChannel = MethodChannel('com.sovereign.tagger/ytdlp');
  const ytdlpEventsChannel = MethodChannel('com.sovereign.tagger/ytdlp_events');

  late Completer<String> searchResult;
  late Completer<String> formatsResult;
  final searchCalls = <Map<String, dynamic>>[];
  final formatsCalls = <Map<String, dynamic>>[];
  final cancelCalls = <Map<String, dynamic>>[];

  void installMocks() {
    searchResult = Completer<String>();
    formatsResult = Completer<String>();
    searchCalls.clear();
    formatsCalls.clear();
    cancelCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      ytdlpChannel,
      (MethodCall call) async {
        switch (call.method) {
          case 'getCapabilities':
            return '{"ffmpeg":true}';
          case 'identifyUrl':
            return '{"status":"success","site":"TEST"}';
          case 'searchMedia':
            searchCalls.add((call.arguments as Map).cast<String, dynamic>());
            return searchResult.future;
          case 'getFormats':
            formatsCalls.add((call.arguments as Map).cast<String, dynamic>());
            return formatsResult.future;
          case 'cancelJob':
            final args = (call.arguments as Map).cast<String, dynamic>();
            cancelCalls.add(args);
            return '{"status":"success","jobId":"${args['jobId']}"}';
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ytdlpEventsChannel, null);
  }

  Future<void> pumpGrabber(WidgetTester tester) async {
    installMocks();
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: TabGrabber())));
    await tester.pump();
  }

  tearDown(clearMocks);

  testWidgets('canceling an in-flight search sends cancelJob with the search jobId', (tester) async {
    await pumpGrabber(tester);

    await tester.enterText(find.byKey(const ValueKey('grabber_artist_field')), 'Test Artist');
    await tester.enterText(find.byKey(const ValueKey('grabber_title_field')), 'Test Title');
    await tester.ensureVisible(find.byKey(const ValueKey('grabber_hunt')));
    await tester.tap(find.byKey(const ValueKey('grabber_hunt')));
    await tester.pump();

    expect(searchCalls, hasLength(1));
    final jobId = searchCalls.single['jobId'] as String?;
    expect(jobId, isNotNull);
    expect(jobId, isNotEmpty);
    expect(find.byKey(const ValueKey('grabber_cancel_lookup')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('grabber_cancel_lookup')));
    await tester.tap(find.byKey(const ValueKey('grabber_cancel_lookup')));
    await tester.pump();

    expect(cancelCalls, hasLength(1));
    expect(cancelCalls.single['jobId'], jobId);
    expect(find.textContaining('Canceling'), findsOneWidget);
    expect(find.byKey(const ValueKey('grabber_cancel_lookup')), findsNothing);

    searchResult.complete('{"status":"canceled","jobId":"$jobId"}');
    await tester.pump();

    expect(find.textContaining('Search Canceled'), findsOneWidget);
    expect(find.byKey(const ValueKey('grabber_cancel_lookup')), findsNothing);
  });

  testWidgets('canceling an in-flight formats fetch sends cancelJob with the formats jobId', (tester) async {
    await pumpGrabber(tester);

    await tester.enterText(find.byKey(const ValueKey('grabber_link_field')), 'https://example.test/watch?v=sample');
    await tester.ensureVisible(find.byKey(const ValueKey('grabber_fetch_all_formats')));
    await tester.tap(find.byKey(const ValueKey('grabber_fetch_all_formats')));
    await tester.pump();

    expect(formatsCalls, hasLength(1));
    final jobId = formatsCalls.single['jobId'] as String?;
    expect(jobId, isNotNull);
    expect(jobId, isNotEmpty);
    expect(find.byKey(const ValueKey('grabber_cancel_lookup')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('grabber_cancel_lookup')));
    await tester.tap(find.byKey(const ValueKey('grabber_cancel_lookup')));
    await tester.pump();

    expect(cancelCalls, hasLength(1));
    expect(cancelCalls.single['jobId'], jobId);

    formatsResult.complete('{"status":"canceled","jobId":"$jobId"}');
    await tester.pump();

    expect(find.textContaining('Formats Fetch Canceled'), findsOneWidget);
    expect(find.byKey(const ValueKey('grabber_cancel_lookup')), findsNothing);
  });
}
