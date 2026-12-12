// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/screens/photos_screen.dart';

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
  final queries = <Map<Object?, Object?>>[];

  setUp(() {
    queries.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      if (call.method == 'requestPermissions') {
        final requested = (call.arguments as List).cast<int>();
        return {for (final value in requested) value: 1};
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, (call) async {
      switch (call.method) {
        case 'sdkInt':
          return 34;
        case 'queryPhotos':
          final args = call.arguments as Map;
          queries.add(args);
          final offset = args['offset'] as int;
          final limit = args['limit'] as int;
          if (offset == 0) return List<Map<String, Object?>>.generate(limit, _row);
          if (offset == limit) return List<Map<String, Object?>>.generate(5, (i) => _row(limit + i));
          return const <Map<String, Object?>>[];
        case 'photoOrientation':
          return 1;
        case 'loadPhotoThumbnail':
          return null;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissions, null);
  });

  testWidgets('loads photos page by page as the grid scrolls', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PhotosScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('120+ photos'), findsOneWidget);
    expect(queries.map((query) => query['offset']), <int>[0]);

    await tester.drag(find.byType(GridView), const Offset(0, -12000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(queries.map((query) => query['offset']), <int>[0, 120]);
    expect(find.textContaining('125 photos'), findsOneWidget);
  });
}
