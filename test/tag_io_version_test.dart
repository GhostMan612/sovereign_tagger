// TagIO ID3v2 version config tests — the Dart side of Kid3 P2 version
// preservation (lib/core/tag_io.dart). The Kotlin behaviour (existing tag
// keeps its version; new tags take the configured default) cannot run on
// this VM (no Android SDK) and is adjudicated by CI; these tests pin the
// Dart contract: validation + the exact method-channel call + the
// ID3V2_VERSION read key flowing through.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/tag_io.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.sovereign.tagger/id3');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'readTags') {
        return <String, String>{'TITLE': 'X', 'ID3V2_VERSION': '3'};
      }
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('setDefaultId3v2Version(3) invokes the channel with version 3',
      () async {
    await TagIO.setDefaultId3v2Version(3);
    expect(calls.length, 1);
    expect(calls.single.method, 'setDefaultId3v2Version');
    expect(calls.single.arguments, {'version': 3});
  });

  test('setDefaultId3v2Version(4) invokes the channel with version 4',
      () async {
    await TagIO.setDefaultId3v2Version(4);
    expect(calls.length, 1);
    expect(calls.single.arguments, {'version': 4});
  });

  test('setDefaultId3v2Version rejects anything but 3 or 4', () async {
    await expectLater(TagIO.setDefaultId3v2Version(2), throwsArgumentError);
    await expectLater(TagIO.setDefaultId3v2Version(5), throwsArgumentError);
    await expectLater(TagIO.setDefaultId3v2Version(0), throwsArgumentError);
    expect(calls, isEmpty);
  });

  test('read passes ID3V2_VERSION through under the documented key',
      () async {
    final tags = await TagIO.read('x.mp3');
    expect(tags[TagIO.id3v2VersionKey], '3');
    expect(TagIO.id3v2VersionKey, 'ID3V2_VERSION');
  });
}
