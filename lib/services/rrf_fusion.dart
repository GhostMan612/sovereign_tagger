// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

class RrfFusion {
  static const double k = 60.0;

  static double score({required int ftsRank, required int vecRank}) =>
      1 / (k + ftsRank) + 1 / (k + vecRank);

  static List<MapEntry<String, double>> fuse(
    Map<String, double> ftsScores,
    Map<String, double> vecScores,
  ) {
    final ftsRanks = _ranks(ftsScores);
    final vecRanks = _ranks(vecScores);
    final fused = <MapEntry<String, double>>[];
    for (final id in <String>{...ftsScores.keys, ...vecScores.keys}) {
      var total = 0.0;
      final ftsRank = ftsRanks[id];
      if (ftsRank != null) total += 1 / (k + ftsRank);
      final vecRank = vecRanks[id];
      if (vecRank != null) total += 1 / (k + vecRank);
      fused.add(MapEntry(id, total));
    }
    fused.sort((a, b) => b.value.compareTo(a.value));
    return fused;
  }

  static Map<String, int> _ranks(Map<String, double> scores) {
    final ordered = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final ranks = <String, int>{};
    for (var i = 0; i < ordered.length; i++) {
      ranks[ordered[i].key] = i + 1;
    }
    return ranks;
  }
}
