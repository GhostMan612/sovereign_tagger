// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_grabber.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ytdlpChannel = MethodChannel('com.sovereign.tagger/ytdlp');
  const ytdlpEventsChannel = MethodChannel('com.sovereign.tagger/ytdlp_events');

  void installMocks() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      ytdlpChannel,
      (MethodCall call) async {
        switch (call.method) {
          case 'getCapabilities':
            return '{"ffmpeg":true}';
          case 'identifyUrl':
            return '{"status":"success","site":"TEST"}';
          case 'downloadMedia':
            final args = (call.arguments as Map).cast<String, dynamic>();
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

  testWidgets('ytdlp event stream error surfaces in status', (tester) async {
    await pumpGrabber(tester);

    const codec = StandardMethodCodec();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'com.sovereign.tagger/ytdlp_events',
      codec.encodeErrorEnvelope(code: 'STREAM_ERROR', message: 'native stream died'),
      (_) {},
    );
    await tester.pump();

    expect(find.textContaining('ERR: Download event stream failed'), findsOneWidget);
  });

  testWidgets('success return without finished event fails the job after the timeout', (tester) async {
    await pumpGrabber(tester);

    await tester.enterText(find.byKey(const ValueKey('grabber_link_field')), 'https://example.test/watch?v=sample');
    await tester.ensureVisible(find.byKey(const ValueKey('grabber_max_audio')));
    await tester.tap(find.byKey(const ValueKey('grabber_max_audio')));
    await tester.pump();
    expect(find.textContaining('Download Started'), findsOneWidget);

    await tester.pump(const Duration(seconds: 11));
    await tester.pump();

    expect(find.textContaining('completion event was lost'), findsOneWidget);
  });
}
