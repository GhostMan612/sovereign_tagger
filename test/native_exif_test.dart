// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// native_exif Dart-side tests — the Dart contract of lib/core/native_exif.dart
// (port of cloudacy/native_exif 0.8.0) against a mocked MethodChannel.
// The Kotlin behaviour (real EXIF read/write against a JPEG) cannot run on
// this VM (no Android SDK) and is adjudicated by CI; the JVM unit test
// android/app/src/test/.../NativeExifBridgeTest.kt covers the Kotlin side
// against test/fixtures/exif-sample.jpg. These tests pin the Dart contract:
// the exact method-channel calls, getLatLong sign handling, getOriginalDate
// parsing (incl. malformed -> null), and close -> StateError.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/native_exif.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.sovereign.tagger/native_exif');
  final calls = <MethodCall>[];

  // Canned native responses, mutable per test.
  var attributesResponse = <String, Object>{
    'GPSLatitude': 44.95,
    'GPSLatitudeRef': 'N',
    'GPSLongitude': 93.09,
    'GPSLongitudeRef': 'W',
    'DateTimeOriginal': '2026:01:15 10:30:00',
    'Make': 'Sovereign',
    'Model': 'TaggerTest',
  };
  var attributeResponses = <String, Object?>{
    'DateTimeOriginal': '2026:01:15 10:30:00',
    'Make': 'Sovereign',
    'GPSLatitude': 44.95,
    'GPSLongitude': 93.09,
  };

  setUp(() {
    calls.clear();
    attributesResponse = <String, Object>{
      'GPSLatitude': 44.95,
      'GPSLatitudeRef': 'N',
      'GPSLongitude': 93.09,
      'GPSLongitudeRef': 'W',
      'DateTimeOriginal': '2026:01:15 10:30:00',
      'Make': 'Sovereign',
      'Model': 'TaggerTest',
    };
    attributeResponses = <String, Object?>{
      'DateTimeOriginal': '2026:01:15 10:30:00',
      'Make': 'Sovereign',
      'GPSLatitude': 44.95,
      'GPSLongitude': 93.09,
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'initPath':
          return 7;
        case 'getAttribute':
          final tag = (call.arguments as Map)['tag'] as String;
          if (tag == 'THROW') {
            throw PlatformException(code: 'EXCEPTION', message: 'boom');
          }
          return attributeResponses[tag];
        case 'getAttributes':
          return attributesResponse;
        case 'setAttribute':
        case 'setAttributes':
        case 'close':
          return null;
        default:
          throw MissingPluginException('no mock for ${call.method}');
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<Exif> openExif() => Exif.fromPath('/x/photo.jpg');

  test('fromPath invokes initPath with the path and returns the native id',
      () async {
    final exif = await openExif();
    expect(exif.active, isTrue);
    expect(calls.length, 1);
    expect(calls.single.method, 'initPath');
    expect(calls.single.arguments, '/x/photo.jpg');
  });

  test('getAttribute returns the string value for a present tag', () async {
    final exif = await openExif();
    expect(await exif.getAttribute<String>('Make'), 'Sovereign');
    expect(calls.last.method, 'getAttribute');
    expect(calls.last.arguments, {'id': 7, 'tag': 'Make'});
  });

  test('getAttribute returns null for a missing tag', () async {
    final exif = await openExif();
    expect(await exif.getAttribute<String>('NoSuchTag'), isNull);
  });

  test('getAttribute returns the double value for a GPS tag', () async {
    final exif = await openExif();
    expect(await exif.getAttribute<double>('GPSLatitude'), 44.95);
  });

  test('getAttribute propagates a native PlatformException', () async {
    final exif = await openExif();
    await expectLater(
      exif.getAttribute<String>('THROW'),
      throwsA(isA<PlatformException>()),
    );
  });

  test('getAttributes returns the native map verbatim', () async {
    final exif = await openExif();
    final attrs = await exif.getAttributes();
    expect(attrs, isNotNull);
    expect(attrs!['Make'], 'Sovereign');
    expect(attrs['GPSLatitude'], 44.95);
    expect(calls.last.method, 'getAttributes');
    expect(calls.last.arguments, {'id': 7});
  });

  test('getLatLong applies N/W signs (lat +, long -)', () async {
    final exif = await openExif();
    final ll = await exif.getLatLong();
    expect(ll, isNotNull);
    expect(ll!.latitude, 44.95);
    expect(ll.longitude, -93.09);
  });

  test('getLatLong applies S/E signs (lat -, long +)', () async {
    attributesResponse['GPSLatitudeRef'] = 'S';
    attributesResponse['GPSLongitudeRef'] = 'E';
    final exif = await openExif();
    final ll = await exif.getLatLong();
    expect(ll, isNotNull);
    expect(ll!.latitude, -44.95);
    expect(ll.longitude, 93.09);
  });

  test('getLatLong returns null when GPS tags are incomplete', () async {
    attributesResponse.remove('GPSLongitudeRef');
    final exif = await openExif();
    expect(await exif.getLatLong(), isNull);
  });

  test('getLatLong returns null when getAttributes returns null', () async {
    // Null attributes: emulate by making the mock return null for this test.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'initPath') return 7;
      return null;
    });
    final exif = await openExif();
    expect(await exif.getLatLong(), isNull);
  });

  test('getOriginalDate parses a well-formed EXIF datetime', () async {
    final exif = await openExif();
    expect(
      await exif.getOriginalDate(),
      DateTime(2026, 1, 15, 10, 30, 0),
    );
  });

  test('getOriginalDate returns null for a malformed datetime', () async {
    attributeResponses['DateTimeOriginal'] = 'not-a-date';
    final exif = await openExif();
    expect(await exif.getOriginalDate(), isNull);
  });

  test('getOriginalDate returns null for an impossible datetime', () async {
    attributeResponses['DateTimeOriginal'] = '2026:13:40 25:61:61';
    final exif = await openExif();
    expect(await exif.getOriginalDate(), isNull);
  });

  test('getOriginalDate returns null for a nonexistent calendar day',
      () async {
    attributeResponses['DateTimeOriginal'] = '2026:02:30 10:30:00';
    final exif = await openExif();
    expect(await exif.getOriginalDate(), isNull);
  });

  test('getOriginalDate returns null when the tag is missing', () async {
    attributeResponses['DateTimeOriginal'] = null;
    final exif = await openExif();
    expect(await exif.getOriginalDate(), isNull);
  });

  test('writeAttribute invokes setAttribute with id/tag/value', () async {
    final exif = await openExif();
    await exif.writeAttribute('UserComment', 'hello');
    expect(calls.last.method, 'setAttribute');
    expect(
      calls.last.arguments,
      {'id': 7, 'tag': 'UserComment', 'value': 'hello'},
    );
  });

  test('writeAttributes invokes setAttributes with the values map', () async {
    final exif = await openExif();
    await exif.writeAttributes({
      'GPSLatitude': 44.95,
      'GPSLongitude': -93.09,
      'UserComment': 'hi',
    });
    expect(calls.last.method, 'setAttributes');
    expect(
      calls.last.arguments,
      {
        'id': 7,
        'values': {
          'GPSLatitude': 44.95,
          'GPSLongitude': -93.09,
          'UserComment': 'hi',
        },
      },
    );
  });

  test('close invokes close and marks the interface inactive', () async {
    final exif = await openExif();
    await exif.close();
    expect(exif.active, isFalse);
    expect(calls.last.method, 'close');
    expect(calls.last.arguments, {'id': 7});
  });

  test('use after close throws StateError (read, write, attributes)',
      () async {
    final exif = await openExif();
    await exif.close();
    final callsAfterClose = calls.length;
    await expectLater(
      exif.getAttribute<String>('Make'),
      throwsStateError,
    );
    await expectLater(exif.getAttributes(), throwsStateError);
    await expectLater(
      exif.writeAttribute('UserComment', 'x'),
      throwsStateError,
    );
    await expectLater(
      exif.writeAttributes({'UserComment': 'x'}),
      throwsStateError,
    );
    // No further channel traffic after close.
    expect(calls.length, callsAfterClose);
  });
}
