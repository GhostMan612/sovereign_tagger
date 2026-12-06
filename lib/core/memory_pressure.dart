// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/painting.dart';
import '../services/ghost_brain.dart';
import 'embedding_service.dart';

class MemoryPressure {
  MemoryPressure._();

  static void releaseCaches() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    EmbeddingGemmaService.instance.releaseCaches();
    GhostBrain.releaseCaches();
  }
}
