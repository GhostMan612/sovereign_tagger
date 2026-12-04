// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:math' as math;

class EqMapper {
  static const List<int> bandFrequencies = [25, 40, 63, 100, 160, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 10000, 16000];

  static double parseGainDb(String? raw) {
    if (raw == null) return double.nan;
    final m = RegExp(r'[-+]?\d+(?:\.\d+)?').firstMatch(raw);
    if (m == null) return double.nan;
    return double.tryParse(m.group(0)!) ?? double.nan;
  }

  static ({double volume, double boostDb}) replayGain({required double gainDb, double peak = 0, double preampDb = 0}) {
    if (gainDb.isNaN) return (volume: 1.0, boostDb: 0.0);
    var g = gainDb + preampDb;
    if (peak > 0) {
      final ceiling = -20 * math.log(peak) / math.ln10;
      if (g > ceiling) g = ceiling;
    }
    if (g <= 0) return (volume: math.pow(10, g / 20).toDouble(), boostDb: 0.0);
    return (volume: 1.0, boostDb: g);
  }
}
