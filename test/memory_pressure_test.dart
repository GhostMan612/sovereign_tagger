// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_service.dart';
import 'package:sovereign_tagger/core/memory_pressure.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';

const _transparentPixel = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('releaseCaches clears the embedding and GhostBrain caches without throwing', () {
    EmbeddingGemmaService.instance.releaseCaches();
    GhostBrain.releaseCaches();
    EmbeddingGemmaService.instance.releaseCaches();
    GhostBrain.releaseCaches();
  });

  testWidgets('releaseCaches evicts the Flutter image cache', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Image.memory(base64Decode(_transparentPixel), width: 100, height: 100),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(PaintingBinding.instance.imageCache.liveImageCount, 1);
    MemoryPressure.releaseCaches();
    expect(PaintingBinding.instance.imageCache.liveImageCount, 0);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Image.memory(base64Decode(_transparentPixel), width: 100, height: 100),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(PaintingBinding.instance.imageCache.currentSizeBytes, greaterThan(0));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(PaintingBinding.instance.imageCache.currentSizeBytes, greaterThan(0));
    MemoryPressure.releaseCaches();
    expect(PaintingBinding.instance.imageCache.currentSizeBytes, 0);
  });
}
