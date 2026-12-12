// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/screens/photos_screen.dart';

const _tinyPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAE0lEQVR4nGP8//8/AwMDEwMYAAAkBgMBXaJOiAAAAABJRU5ErkJggg==';

Map<String, Object?> _row(int index) => {
      'id': index,
      'uri': 'content://media/external/images/media/$index',
      'path': '/storage/emulated/0/Pictures/IMG_$index.jpg',
      'displayName': 'IMG_$index.jpg',
      'mime': 'image/jpeg',
      'size': 1024,
      'dateAdded': 100000 - index,
      'width': 320,
      'height': 320,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  final methods = <String>[];

  setUp(() {
    methods.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      if (call.method == 'requestPermissions') {
        final requested = (call.arguments as List).cast<int>();
        return {for (final value in requested) value: 1};
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, (call) async {
      methods.add(call.method);
      switch (call.method) {
        case 'sdkInt':
          return 34;
        case 'queryPhotos':
          return <Map<String, Object?>>[_row(0)];
        case 'photoOrientation':
          return 6;
        case 'loadPhotoThumbnail':
          return null;
        case 'loadPhoto':
          return base64Decode(_tinyPngBase64);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissions, null);
  });

  testWidgets('viewer does not re-apply EXIF orientation to already-corrected bytes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PhotosScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(methods, contains('loadPhoto'));
    expect(methods, isNot(contains('photoOrientation')));
  });
}
