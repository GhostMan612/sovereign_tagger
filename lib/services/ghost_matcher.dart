// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// GhostMatcher — Beets-ported weighted catalog matching for GhostBrain.
//
// Ported from Beets (MIT, https://github.com/beetbox/beets), master
// 34723d89499a067a3956295efafd34ebfbd820d1, v2.15.0 — the Distance
// accumulator, music-aware string distance, track/album distance,
// optimal track assignment, Recommendation tiers, and the no-match
// discipline in beets/autotag/distance.py and beets/autotag/match.py.
// The sampled Beets files carry no per-file header; the repo-level MIT
// LICENSE is the grant, reproduced in full below.
//
// The MIT License
//
// Copyright (c) 2010-2016 Adrian Sampson
//
// Permission is hereby granted, free of charge, to any person obtaining a
// copy of this software and associated documentation files (the
// "Software"), to deal in the Software without restriction, including
// without limitation the rights to use, copy, modify, merge, publish,
// distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to
// the following conditions:
//
// The above copyright notice and this permission notice shall be included
// in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
// OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
// MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
// IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
// CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
// TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
// SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
//
// Porting notes (Dart vs Python Beets):
// - Beets' `unidecode` full transliteration is replaced by Latin
//   diacritic folding plus Unicode-letter-preserving normalization;
//   non-Latin scripts compare as themselves, not transliterated.
// - Beets' LAPJV native assignment is replaced by a pure-Dart O(n^3)
//   Hungarian implementation (no native dependency added).
// - Beets' AST-compiling template engine was NOT ported (out of scope
//   for this PR); the matcher informs matching only, never naming —
//   Sentinel naming policy stays LOCKED and untouched.
// - Thresholds keep Beets' defaults (strong <= 0.04, medium <= 0.25);
//   they are tuned for a curated catalog and Tagger's on-device sources
//   may need recalibration (open calibration question, not decided here).

import 'dart:math' as math;

/// Default weights and thresholds, ported from Beets'
/// `config_default.yaml` (`match.distance_weights`, `match` thresholds).
class GhostMatcherDefaults {
  static const Map<String, double> weights = {
    'album_id': 5.0,
    'track_id': 5.0,
    'artist': 3.0,
    'album': 3.0,
    'track_title': 3.0,
    'data_source': 2.0,
    'tracks': 2.0,
    'track_artist': 2.0,
    'track_length': 2.0,
    'media': 1.0,
    'mediums': 1.0,
    'year': 1.0,
    'medium': 1.0,
    'track_index': 1.0,
    'missing_tracks': 0.9,
    'unmatched_tracks': 0.6,
    'country': 0.5,
    'label': 0.5,
    'catalognum': 0.5,
    'albumdisambig': 0.5,
  };

  /// Distance <= this is a strong recommendation (Beets: `< 0.04`).
  static const double strongRecThresh = 0.04;

  /// Distance <= this is a medium recommendation.
  static const double mediumRecThresh = 0.25;

  /// Gap between the 1st and 2nd candidate that still earns a `low`
  /// recommendation when the absolute distance is mediocre.
  static const double recGapThresh = 0.25;

  /// Track-length difference ignored entirely (seconds).
  static const double trackLengthGraceSeconds = 10.0;

  /// Track-length difference that saturates the penalty (seconds).
  static const double trackLengthMaxSeconds = 30.0;

  /// Penalty when a candidate comes from a different source than the
  /// item's existing source (only when more than one source exists).
  static const double dataSourceMismatchPenalty = 0.5;

  /// Per-penalty recommendation caps (Beets `match.max_rec`): a match
  /// carrying one of these penalties can never be recommended above the
  /// cap — a match missing tracks can never be "strong".
  static const Map<String, GhostRecommendation> maxRec = {
    'missing_tracks': GhostRecommendation.medium,
    'unmatched_tracks': GhostRecommendation.medium,
  };
}

/// Artist spellings that mark a various-artists release (Beets
/// `distance.py` `VA_ARTISTS`). Artist penalties are skipped at album
/// level for VA releases, and track-artist penalties only apply then.
const Set<String> ghostVaArtists = {
  '',
  'various artists',
  'various',
  'va',
  'unknown',
};

/// Latin diacritic folding table (lowercase code unit -> ASCII base).
/// Beets uses `unidecode`; this covers Latin-1 Supplement and the
/// Latin Extended-A range Tagger's library text realistically contains.
const Map<int, String> _diacriticFold = {
  0x00E0: 'a', 0x00E1: 'a', 0x00E2: 'a', 0x00E3: 'a', 0x00E4: 'a',
  0x00E5: 'a', 0x0101: 'a', 0x0103: 'a', 0x0105: 'a',
  0x00E7: 'c', 0x0107: 'c', 0x0109: 'c', 0x010B: 'c', 0x010D: 'c',
  0x010F: 'd', 0x0111: 'd',
  0x00E8: 'e', 0x00E9: 'e', 0x00EA: 'e', 0x00EB: 'e', 0x0113: 'e',
  0x0115: 'e', 0x0117: 'e', 0x0119: 'e', 0x011B: 'e',
  0x011D: 'g', 0x011F: 'g', 0x0121: 'g', 0x0123: 'g',
  0x0125: 'h', 0x0127: 'h',
  0x00EC: 'i', 0x00ED: 'i', 0x00EE: 'i', 0x00EF: 'i', 0x0129: 'i',
  0x012B: 'i', 0x012D: 'i', 0x012F: 'i', 0x0131: 'i',
  0x0133: 'ij', 0x0135: 'j',
  0x0137: 'k',
  0x013A: 'l', 0x013C: 'l', 0x013E: 'l', 0x0140: 'l', 0x0142: 'l',
  0x00F1: 'n', 0x0144: 'n', 0x0146: 'n', 0x0148: 'n',
  0x00F2: 'o', 0x00F3: 'o', 0x00F4: 'o', 0x00F5: 'o', 0x00F6: 'o',
  0x00F8: 'o', 0x014D: 'o', 0x014F: 'o', 0x0151: 'o',
  0x0153: 'oe',
  0x0155: 'r', 0x0157: 'r', 0x0159: 'r',
  0x015B: 's', 0x015D: 's', 0x015F: 's', 0x0161: 's',
  0x00DF: 'ss',
  0x0163: 't', 0x0165: 't', 0x0167: 't',
  0x00F9: 'u', 0x00FA: 'u', 0x00FB: 'u', 0x00FC: 'u', 0x0169: 'u',
  0x016B: 'u', 0x016D: 'u', 0x016F: 'u', 0x0171: 'u', 0x0173: 'u',
  0x0175: 'w',
  0x00FD: 'y', 0x00FF: 'y', 0x0177: 'y',
  0x017A: 'z', 0x017C: 'z', 0x017E: 'z',
  0x00E6: 'ae', 0x00F0: 'd', 0x00FE: 'th',
};

String _foldDiacritics(String input) {
  final out = StringBuffer();
  for (final unit in input.codeUnits) {
    out.write(_diacriticFold[unit] ?? String.fromCharCode(unit));
  }
  return out.toString();
}

final RegExp _nonAlphanumeric = RegExp(r'[^\p{L}\p{N}]', unicode: true);

int _levenshtein(String a, String b) {
  final aUnits = a.codeUnits;
  final bUnits = b.codeUnits;
  if (aUnits.isEmpty) return bUnits.length;
  if (bUnits.isEmpty) return aUnits.length;
  var prev = List<int>.generate(bUnits.length + 1, (j) => j);
  var curr = List<int>.filled(bUnits.length + 1, 0);
  for (var i = 1; i <= aUnits.length; i++) {
    curr[0] = i;
    for (var j = 1; j <= bUnits.length; j++) {
      final cost = aUnits[i - 1] == bUnits[j - 1] ? 0 : 1;
      curr[j] = math.min(
        math.min(prev[j] + 1, curr[j - 1] + 1),
        prev[j - 1] + cost,
      );
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[bUnits.length];
}

double _stringDistBasic(String str1, String str2) {
  final s1 = _foldDiacritics(str1.toLowerCase())
      .replaceAll(_nonAlphanumeric, '');
  final s2 = _foldDiacritics(str2.toLowerCase())
      .replaceAll(_nonAlphanumeric, '');
  if (s1.isEmpty && s2.isEmpty) return 0.0;
  return _levenshtein(s1, s2) / math.max(s1.length, s2.length);
}

/// Music-aware string distance, ported from Beets `string_dist`
/// (`distance.py`). NULL-safe by construction: null/null is 0.0, a
/// one-sided null is 1.0. Trailing "the/a/an" is moved to the front,
/// `&` becomes "and", and version noise is discounted, not deleted:
/// leading "the" x0.1, `(EP|single)` x0.0, `feat/ft/featuring` x0.1,
/// parenthesized material x0.3, bracketed material x0.3, `(pt.|part)`
/// x0.2. Each pattern is stripped, the distance re-measured, and only
/// the improvement is charged at the reduced weight.
double ghostStringDistance(String? str1, String? str2) {
  if (str1 == null && str2 == null) return 0.0;
  if (str1 == null || str2 == null) return 1.0;

  var s1 = str1.toLowerCase();
  var s2 = str2.toLowerCase();

  for (final word in const ['the', 'a', 'an']) {
    if (s1.endsWith(', $word')) {
      s1 = '$word ${s1.substring(0, s1.length - word.length - 2)}';
    }
    if (s2.endsWith(', $word')) {
      s2 = '$word ${s2.substring(0, s2.length - word.length - 2)}';
    }
  }

  s1 = s1.replaceAll('&', 'and');
  s2 = s2.replaceAll('&', 'and');

  var baseDist = _stringDistBasic(s1, s2);
  var penalty = 0.0;
  for (final (pattern, weight) in const [
    (r'^the ', 0.1),
    (r'[\[\(]?(ep|single)[\]\)]?', 0.0),
    (r'[\[\(]?\b(featuring|feat|ft)\b[\. :].+', 0.1),
    (r'\(.*?\)', 0.3),
    (r'\[.*?\]', 0.3),
    (r'(, )?(pt\.|part) .+', 0.2),
  ]) {
    final regex = RegExp(pattern);
    final caseStr1 = s1.replaceAll(regex, '');
    final caseStr2 = s2.replaceAll(regex, '');
    if (caseStr1 != s1 || caseStr2 != s2) {
      final caseDist = _stringDistBasic(caseStr1, caseStr2);
      final caseDelta = math.max(0.0, baseDist - caseDist);
      if (caseDelta == 0.0) continue;
      s1 = caseStr1;
      s2 = caseStr2;
      baseDist = caseDist;
      penalty += weight * caseDelta;
    }
  }
  return baseDist + penalty;
}

/// Weighted, normalized, per-field distance accumulator, ported from
/// Beets `Distance` (`distance.py`). Every penalty is named, weighted,
/// and explainable: `distance` is raw/max in 0.0-1.0, `items()` lists
/// per-key weighted distances worst-first (what a UI prints as
/// `≠ artist, year, ...` next to a candidate).
class GhostDistance {
  final Map<String, List<double>> _penalties = {};

  Map<String, double> get weights => GhostMatcherDefaults.weights;

  /// Normalized distance across all penalties (0.0-1.0).
  double get distance {
    final max = maxDistance;
    if (max > 0.0) return rawDistance / max;
    return 0.0;
  }

  /// Normalization factor: sum of weight x penalty count.
  double get maxDistance {
    var total = 0.0;
    for (final entry in _penalties.entries) {
      total += entry.value.length * (weights[entry.key] ?? 0.0);
    }
    return total;
  }

  /// Denormalized distance: sum of penalty x weight.
  double get rawDistance {
    var total = 0.0;
    for (final entry in _penalties.entries) {
      total += entry.value.fold(0.0, (a, b) => a + b) *
          (weights[entry.key] ?? 0.0);
    }
    return total;
  }

  /// Weighted normalized distance for one penalty key (0.0 if absent).
  double operator [](String key) {
    final penalties = _penalties[key];
    if (penalties == null) return 0.0;
    final max = maxDistance;
    if (max == 0.0) return 0.0;
    return penalties.fold(0.0, (a, b) => a + b) *
        (weights[key] ?? 0.0) /
        max;
  }

  /// Penalty keys with a nonzero weighted distance.
  Set<String> get keys => {for (final (key, _) in items()) key};

  /// (key, weighted distance) pairs, worst first, zeroes omitted.
  List<(String, double)> items() {
    final list = <(String, double)>[];
    for (final key in _penalties.keys) {
      final dist = this[key];
      if (dist > 0.0) list.add((key, dist));
    }
    list.sort((a, b) {
      final byDist = b.$2.compareTo(a.$2);
      return byDist != 0 ? byDist : a.$1.compareTo(b.$1);
    });
    return list;
  }

  /// Human-readable penalty names, worst first (`≠ artist, year`).
  List<String> get genericPenaltyKeys => [
        for (final (key, _) in items())
          key.replaceAll('album_', '').replaceAll('track_', '').replaceAll('_', ' '),
      ];

  void update(GhostDistance other) {
    for (final entry in other._penalties.entries) {
      _penalties.putIfAbsent(entry.key, () => []).addAll(entry.value);
    }
  }

  /// Adds a distance penalty. `dist` must be in 0.0-1.0.
  void add(String key, double dist) {
    if (dist.isNaN || dist < 0.0 || dist > 1.0) {
      throw ArgumentError('`dist` must be between 0.0 and 1.0, not $dist');
    }
    _penalties.putIfAbsent(key, () => []).add(dist);
  }

  void addString(String key, String? str1, String? str2) {
    add(key, ghostStringDistance(str1, str2));
  }

  void addEquality(String key, Object? value, Object? option) {
    add(key, value == option ? 0.0 : 1.0);
  }

  void addExpr(String key, bool expr) {
    add(key, expr ? 1.0 : 0.0);
  }

  void addNumber(String key, int number1, int number2) {
    final diff = (number1 - number2).abs();
    if (diff == 0) {
      add(key, 0.0);
    } else {
      for (var i = 0; i < diff; i++) {
        add(key, 1.0);
      }
    }
  }

  void addRatio(String key, double number1, double number2) {
    final number = math.max(math.min(number1, number2), 0.0);
    add(key, number2 == 0.0 ? 0.0 : number / number2);
  }

  /// Provenance penalty: switching catalog sources costs confidence.
  /// Only applies when more than one source plugin exists (Beets
  /// `Distance.add_data_source`).
  void addDataSource(String? before, String? after, int sourceCount) {
    if (before != after && (before != null || sourceCount > 1)) {
      add('data_source', GhostMatcherDefaults.dataSourceMismatchPenalty);
    }
  }
}

/// A local file to match, as a plain snapshot (Beets `Item` side).
/// Candidate data is immutable until the user confirms, then applied
/// in one update — the matcher never mutates the live item.
class GhostMatchItem {
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final int trackNo;
  final int discNo;
  final int? durationMs;
  final int? year;
  final String? albumId;
  final String? trackId;
  final String? dataSource;

  const GhostMatchItem({
    required this.title,
    required this.artist,
    required this.album,
    this.albumArtist = '',
    this.trackNo = 0,
    this.discNo = 0,
    this.durationMs,
    this.year,
    this.albumId,
    this.trackId,
    this.dataSource,
  });
}

/// One track of a catalog candidate (Beets `TrackInfo` side).
class GhostTrackCandidate {
  final String title;
  final String artist;
  final int index;
  final int mediumIndex;
  final int? medium;
  final double? lengthSeconds;
  final String? trackId;
  final String? dataSource;

  const GhostTrackCandidate({
    required this.title,
    this.artist = '',
    required this.index,
    int? mediumIndex,
    this.medium,
    this.lengthSeconds,
    this.trackId,
    this.dataSource,
  }) : mediumIndex = mediumIndex ?? index;
}

/// One album candidate from a catalog source (Beets `AlbumInfo` side).
class GhostAlbumCandidate {
  final String? albumId;
  final String artist;
  final String album;
  final String albumArtist;
  final int? year;
  final int? originalYear;
  final String? country;
  final String? label;
  final String? catalogNumber;
  final String? disambiguation;
  final List<GhostTrackCandidate> tracks;
  final String? dataSource;

  const GhostAlbumCandidate({
    this.albumId,
    required this.artist,
    required this.album,
    this.albumArtist = '',
    this.year,
    this.originalYear,
    this.country,
    this.label,
    this.catalogNumber,
    this.disambiguation,
    required this.tracks,
    this.dataSource,
  });

  /// True when this is a various-artists release (Beets `AlbumInfo.va`).
  bool get isVariousArtists =>
      ghostVaArtists.contains(albumArtist.toLowerCase()) ||
      ghostVaArtists.contains(artist.toLowerCase());
}

/// Per-track distances behind one album score.
class GhostAlbumScoring {
  final GhostDistance distance;
  final Map<GhostTrackCandidate, GhostDistance> trackDistances;
  final int missingCount;
  final int unmatchedCount;

  const GhostAlbumScoring({
    required this.distance,
    required this.trackDistances,
    required this.missingCount,
    required this.unmatchedCount,
  });

  /// Album-level plus every track-level penalty key (drives the
  /// recommendation downgrade caps).
  Set<String> get penaltyKeys => {
        ...distance.keys,
        for (final d in trackDistances.values) ...d.keys,
      };
}

/// One scored album candidate.
class GhostAlbumMatch {
  final GhostAlbumCandidate candidate;
  final GhostDistance distance;
  final GhostTrackAssignment assignment;
  final GhostAlbumScoring scoring;

  const GhostAlbumMatch({
    required this.candidate,
    required this.distance,
    required this.assignment,
    required this.scoring,
  });
}

/// One scored singleton-track candidate.
class GhostTrackMatch {
  final GhostTrackCandidate candidate;
  final GhostDistance distance;

  const GhostTrackMatch({required this.candidate, required this.distance});
}

/// Optimal track-to-track assignment (Beets `assign_items`): the
/// matched pairs, plus leftovers on both sides, sorted
/// deterministically — exactly what an "unmatched tracks" UI needs.
class GhostTrackAssignment {
  final List<(GhostMatchItem, GhostTrackCandidate)> pairs;
  final List<GhostMatchItem> extraItems;
  final List<GhostTrackCandidate> extraTracks;

  const GhostTrackAssignment({
    required this.pairs,
    required this.extraItems,
    required this.extraTracks,
  });
}

/// 4-level recommendation (Beets `Recommendation` IntEnum).
enum GhostRecommendation { none, low, medium, strong }

/// A ranked set of candidates plus the recommendation for the best one.
class GhostMatchProposal {
  final List<GhostAlbumMatch> matches;
  final GhostRecommendation recommendation;

  /// True when the ID-consensus fast path returned without a text
  /// search (Beets `tag_album`).
  final bool usedIdFastPath;

  const GhostMatchProposal({
    required this.matches,
    required this.recommendation,
    this.usedIdFastPath = false,
  });

  GhostAlbumMatch? get best => matches.isEmpty ? null : matches.first;
}

/// A ranked set of singleton-track candidates plus the recommendation.
class GhostTrackProposal {
  final List<GhostTrackMatch> matches;
  final GhostRecommendation recommendation;

  const GhostTrackProposal({
    required this.matches,
    required this.recommendation,
  });

  GhostTrackMatch? get best => matches.isEmpty ? null : matches.first;
}

/// What the session does when the matcher returns no usable candidate
/// (Beets `none_rec_action`).
enum GhostNoMatchAction { skip, asIs, ask }

/// The only choices the no-match prompt offers (Beets
/// `choose_candidate` zero-candidate branch): Skip / Use-as-is /
/// manual-search / manual-ID / rescan. No silent best-guess write.
enum GhostNoMatchPromptOption {
  skip,
  asIs,
  manualSearch,
  manualId,
  rescan;

  String get label => switch (this) {
        GhostNoMatchPromptOption.skip => 'Skip',
        GhostNoMatchPromptOption.asIs => 'Use as-is',
        GhostNoMatchPromptOption.manualSearch => 'Manual search',
        GhostNoMatchPromptOption.manualId => 'Manual ID',
        GhostNoMatchPromptOption.rescan => 'Rescan',
      };
}

/// Choices offered when a recommendation exists (Beets
/// `choose_candidate` non-none branch).
enum GhostChoicePromptOption {
  apply,
  moreCandidates,
  skip,
  asIs;

  String get label => switch (this) {
        GhostChoicePromptOption.apply => 'Apply',
        GhostChoicePromptOption.moreCandidates => 'More candidates',
        GhostChoicePromptOption.skip => 'Skip',
        GhostChoicePromptOption.asIs => 'Use as-is',
      };
}

/// The outcome of applying a no-match action at session level.
class GhostNoMatchOutcome {
  /// Sentinel mark applied on as-is import. Must stay equal to
  /// `SentinelUncompletableReason.noCatalogMatch` (pinned by test).
  static const String noCatalogMatchMark = 'NO_CATALOG_MATCH';

  final GhostNoMatchAction action;

  /// Do not import this item at all.
  final bool skipImport;

  /// Import the item with its existing tags, marked NO_CATALOG_MATCH.
  final bool importAsIs;

  /// Ask the user (prompt offers only the no-match five).
  final bool promptUser;

  /// Import-log action string (`skip` / `asis`, Beets `tag_log`).
  final String logAction;

  const GhostNoMatchOutcome({
    required this.action,
    required this.skipImport,
    required this.importAsIs,
    required this.promptUser,
    required this.logAction,
  });
}

/// One import-log entry (Beets `tag_log("skip")` / `tag_log("asis")`).
/// Every Skip and As-is is written to the import log — a below-threshold
/// outcome is recorded and visible, never silent.
class GhostImportLogEntry {
  final String label;
  final String action;
  final String reason;
  final DateTime recordedAt;

  const GhostImportLogEntry({
    required this.label,
    required this.action,
    required this.reason,
    required this.recordedAt,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'action': action,
        'reason': reason,
        'recordedAt': recordedAt.toIso8601String(),
      };
}

/// In-memory import log. The session owns persistence (serialize via
/// [entries] / `toJson`); the matcher only records.
class GhostImportLog {
  final List<GhostImportLogEntry> _entries = [];

  List<GhostImportLogEntry> get entries => List.unmodifiable(_entries);

  void recordSkip({required String label, String reason = 'no matching release', DateTime? at}) {
    _entries.add(GhostImportLogEntry(
      label: label,
      action: 'skip',
      reason: reason,
      recordedAt: at ?? DateTime.now(),
    ));
  }

  void recordAsIs({required String label, String reason = 'no matching release', DateTime? at}) {
    _entries.add(GhostImportLogEntry(
      label: label,
      action: 'asis',
      reason: reason,
      recordedAt: at ?? DateTime.now(),
    ));
  }

  void recordDuplicateSkip({required String label, String reason = 'duplicate', DateTime? at}) {
    _entries.add(GhostImportLogEntry(
      label: label,
      action: 'duplicate-skip',
      reason: reason,
      recordedAt: at ?? DateTime.now(),
    ));
  }

  void clear() => _entries.clear();
}

/// Pure-Dart Hungarian (Kuhn-Munkres, O(n^3)) linear assignment for a
/// rectangular cost matrix. Returns, per row, the assigned column index
/// or -1 when the row is left unassigned (an extra item). Costs must be
/// finite and non-negative; the matcher passes normalized 0.0-1.0
/// distances. This replaces Beets' LAPJV native dependency — no native
/// dependency is added by this port.
List<int> solveAssignment(List<List<double>> costs) {
  final rows = costs.length;
  if (rows == 0) return const [];
  final cols = costs[0].length;
  if (cols == 0) return List<int>.filled(rows, -1);
  final n = math.max(rows, cols);
  const dummyCost = 2.0;
  final square = List<List<double>>.generate(
    n,
    (i) => List<double>.generate(
      n,
      (j) => i < rows && j < cols ? costs[i][j] : dummyCost,
    ),
  );

  final u = List<double>.filled(n + 1, 0.0);
  final v = List<double>.filled(n + 1, 0.0);
  final p = List<int>.filled(n + 1, 0);
  final way = List<int>.filled(n + 1, 0);
  for (var i = 1; i <= n; i++) {
    p[0] = i;
    var j0 = 0;
    final minv = List<double>.filled(n + 1, double.infinity);
    final used = List<bool>.filled(n + 1, false);
    do {
      used[j0] = true;
      final i0 = p[j0];
      var delta = double.infinity;
      var j1 = 0;
      for (var j = 1; j <= n; j++) {
        if (used[j]) continue;
        final cur = square[i0 - 1][j - 1] - u[i0] - v[j];
        if (cur < minv[j]) {
          minv[j] = cur;
          way[j] = j0;
        }
        if (minv[j] < delta) {
          delta = minv[j];
          j1 = j;
        }
      }
      for (var j = 0; j <= n; j++) {
        if (used[j]) {
          u[p[j]] += delta;
          v[j] -= delta;
        } else {
          minv[j] -= delta;
        }
      }
      j0 = j1;
    } while (p[j0] != 0);
    do {
      final j1 = way[j0];
      p[j0] = p[j1];
      j0 = j1;
    } while (j0 != 0);
  }

  final assignment = List<int>.filled(rows, -1);
  for (var j = 1; j <= n; j++) {
    if (p[j] != 0 && p[j] <= rows && j <= cols) {
      assignment[p[j] - 1] = j - 1;
    }
  }
  return assignment;
}

/// The matcher: weighted Distance scoring, optimal track assignment,
/// Recommendation tiers, ID-consensus fast path, multi-source
/// fan-out, and the 3-layer no-match discipline.
class GhostMatcher {
  const GhostMatcher();

  /// Per-track distance (Beets `track_distance`).
  GhostDistance trackDistance(
    GhostMatchItem item,
    GhostTrackCandidate track, {
    bool includeArtist = false,
    int sourceCount = 1,
  }) {
    final dist = GhostDistance();

    if (track.lengthSeconds != null && item.durationMs != null) {
      final diff = (item.durationMs! / 1000.0 - track.lengthSeconds!).abs() -
          GhostMatcherDefaults.trackLengthGraceSeconds;
      dist.addRatio(
        'track_length',
        diff,
        GhostMatcherDefaults.trackLengthMaxSeconds,
      );
    }

    dist.addString('track_title', item.title, track.title);

    if (includeArtist &&
        track.artist.isNotEmpty &&
        !ghostVaArtists.contains(item.artist.toLowerCase())) {
      dist.addString('track_artist', item.artist, track.artist);
    }

    if (track.index > 0 && item.trackNo > 0) {
      final changed = item.trackNo != track.mediumIndex &&
          item.trackNo != track.index;
      dist.addExpr('track_index', changed);
    }

    if (item.trackId != null && item.trackId!.isNotEmpty) {
      dist.addExpr('track_id', item.trackId != track.trackId);
    }

    if (track.medium != null && item.discNo > 0) {
      dist.addExpr('medium', item.discNo != track.medium);
    }

    dist.addDataSource(item.dataSource, track.dataSource, sourceCount);
    return dist;
  }

  /// Globally optimal one-to-one pairing of local items to candidate
  /// tracks (Beets `assign_items`, LAPJV replaced by pure-Dart
  /// Hungarian). Leftovers are returned as extras, sorted
  /// deterministically.
  GhostTrackAssignment assignTracks(
    List<GhostMatchItem> items,
    List<GhostTrackCandidate> tracks, {
    int sourceCount = 1,
    bool includeArtist = false,
  }) {
    final costs = <List<double>>[
      for (final item in items)
        [
          for (final track in tracks)
            trackDistance(
              item,
              track,
              includeArtist: includeArtist,
              sourceCount: sourceCount,
            ).distance,
        ],
    ];
    final assigned = solveAssignment(costs);
    final pairs = <(GhostMatchItem, GhostTrackCandidate)>[];
    final usedTracks = <int>{};
    for (var i = 0; i < items.length; i++) {
      final j = assigned[i];
      if (j >= 0) {
        pairs.add((items[i], tracks[j]));
        usedTracks.add(j);
      }
    }
    final extraItems = <GhostMatchItem>[
      for (var i = 0; i < items.length; i++)
        if (assigned[i] < 0) items[i],
    ];
    extraItems.sort((a, b) {
      final byDisc = a.discNo.compareTo(b.discNo);
      if (byDisc != 0) return byDisc;
      final byTrack = a.trackNo.compareTo(b.trackNo);
      return byTrack != 0 ? byTrack : a.title.compareTo(b.title);
    });
    final extraTracks = <GhostTrackCandidate>[
      for (var j = 0; j < tracks.length; j++)
        if (!usedTracks.contains(j)) tracks[j],
    ];
    extraTracks.sort((a, b) {
      final byIndex = a.index.compareTo(b.index);
      return byIndex != 0 ? byIndex : a.title.compareTo(b.title);
    });
    return GhostTrackAssignment(
      pairs: pairs,
      extraItems: extraItems,
      extraTracks: extraTracks,
    );
  }

  /// Album distance for one candidate (Beets `distance`). `pairs` are
  /// the assigned (item, track) pairs; `missingCount` is candidate
  /// tracks with no local item; `unmatchedCount` is local items with
  /// no candidate track.
  GhostAlbumScoring scoreAlbumCandidate({
    required String localArtist,
    required String localAlbum,
    required int? localYear,
    required String? localAlbumId,
    required String? localDataSource,
    required GhostAlbumCandidate candidate,
    required List<(GhostMatchItem, GhostTrackCandidate)> pairs,
    required int missingCount,
    required int unmatchedCount,
    int sourceCount = 1,
  }) {
    final dist = GhostDistance();

    if (!candidate.isVariousArtists) {
      dist.addString('artist', localArtist, candidate.artist);
    }

    dist.addString('album', localAlbum, candidate.album);

    if (localYear != null && candidate.year != null) {
      if (localYear == candidate.year ||
          localYear == candidate.originalYear) {
        dist.add('year', 0.0);
      } else if (candidate.originalYear != null) {
        final diff = (localYear - candidate.year!).abs().toDouble();
        final diffMax =
            (DateTime.now().year - candidate.originalYear!).abs().toDouble();
        dist.addRatio('year', diff, diffMax);
      } else {
        dist.add('year', 1.0);
      }
    }

    // Country / label / catalog number / disambiguation: Beets only
    // penalizes these when BOTH sides carry a value. Tagger items
    // carry no local value for them yet, so no penalty is added here
    // (candidate fields are kept on the candidate for future use).

    if (localAlbumId != null && localAlbumId.isNotEmpty) {
      dist.addEquality('album_id', localAlbumId, candidate.albumId);
    }

    final trackDistances = <GhostTrackCandidate, GhostDistance>{};
    for (final (item, track) in pairs) {
      final td = trackDistance(
        item,
        track,
        includeArtist: candidate.isVariousArtists,
        sourceCount: sourceCount,
      );
      trackDistances[track] = td;
      dist.add('tracks', td.distance);
    }

    for (var i = 0; i < missingCount; i++) {
      dist.add('missing_tracks', 1.0);
    }
    for (var i = 0; i < unmatchedCount; i++) {
      dist.add('unmatched_tracks', 1.0);
    }

    dist.addDataSource(localDataSource, candidate.dataSource, sourceCount);
    return GhostAlbumScoring(
      distance: dist,
      trackDistances: trackDistances,
      missingCount: missingCount,
      unmatchedCount: unmatchedCount,
    );
  }

  /// Recommendation for a sorted list of scored matches (Beets
  /// `_recommendation`): strong/medium by absolute distance, low for a
  /// lone candidate or a large gap to the 2nd candidate, none when
  /// candidates are too close together — then downgraded by the
  /// per-penalty caps of the best match's keys.
  GhostRecommendation recommend(
    List<GhostAlbumMatch> sortedMatches,
  ) {
    if (sortedMatches.isEmpty) return GhostRecommendation.none;
    final best = sortedMatches.first;
    final minDist = best.distance.distance;
    GhostRecommendation rec;
    if (minDist < GhostMatcherDefaults.strongRecThresh) {
      rec = GhostRecommendation.strong;
    } else if (minDist <= GhostMatcherDefaults.mediumRecThresh) {
      rec = GhostRecommendation.medium;
    } else if (sortedMatches.length == 1) {
      rec = GhostRecommendation.low;
    } else if (sortedMatches[1].distance.distance - minDist >=
        GhostMatcherDefaults.recGapThresh) {
      rec = GhostRecommendation.low;
    } else {
      return GhostRecommendation.none;
    }

    for (final key in best.scoring.penaltyKeys) {
      final cap = GhostMatcherDefaults.maxRec[key];
      if (cap != null && cap.index < rec.index) {
        rec = cap;
      }
    }
    return rec;
  }

  /// Recommendation for sorted singleton-track matches (same tiers and
  /// caps as [recommend], without album-level keys).
  GhostRecommendation recommendTracks(
    List<GhostTrackMatch> sortedMatches,
  ) {
    if (sortedMatches.isEmpty) return GhostRecommendation.none;
    final minDist = sortedMatches.first.distance.distance;
    GhostRecommendation rec;
    if (minDist < GhostMatcherDefaults.strongRecThresh) {
      rec = GhostRecommendation.strong;
    } else if (minDist <= GhostMatcherDefaults.mediumRecThresh) {
      rec = GhostRecommendation.medium;
    } else if (sortedMatches.length == 1) {
      rec = GhostRecommendation.low;
    } else if (sortedMatches[1].distance.distance - minDist >=
        GhostMatcherDefaults.recGapThresh) {
      rec = GhostRecommendation.low;
    } else {
      return GhostRecommendation.none;
    }
    for (final key in sortedMatches.first.distance.keys) {
      final cap = GhostMatcherDefaults.maxRec[key];
      if (cap != null && cap.index < rec.index) {
        rec = cap;
      }
    }
    return rec;
  }

  /// Full album match (Beets `tag_album` shape): ID-consensus fast
  /// path, then full competition across all candidates, sorted by
  /// distance. Zero-track candidates are dropped and candidates are
  /// deduplicated by (data source, album id) — the dedup identity
  /// when multiple sources can return the same release.
  GhostMatchProposal matchAlbum({
    required List<GhostMatchItem> items,
    required List<GhostAlbumCandidate> candidates,
    String? existingAlbumId,
    bool idConsensus = false,
    int sourceCount = 1,
  }) {
    if (items.isEmpty) {
      return const GhostMatchProposal(
        matches: [],
        recommendation: GhostRecommendation.none,
      );
    }

    final localAlbum = items
        .map((i) => i.album)
        .firstWhere((a) => a.isNotEmpty, orElse: () => '');
    final localArtist = items
        .map((i) => i.albumArtist.isNotEmpty ? i.albumArtist : i.artist)
        .firstWhere((a) => a.isNotEmpty, orElse: () => '');
    final localYear = items
        .map((i) => i.year)
        .firstWhere((y) => y != null, orElse: () => null);
    final albumIds = {
      for (final i in items)
        if (i.albumId != null && i.albumId!.isNotEmpty) i.albumId!,
    };
    final localAlbumId = albumIds.length == 1 ? albumIds.single : null;
    final localDataSource = items
        .map((i) => i.dataSource)
        .firstWhere((s) => s != null, orElse: () => null);

    final deduped = <GhostAlbumCandidate>[];
    final seenIds = <(String?, String?)>{};
    for (final candidate in candidates) {
      if (candidate.tracks.isEmpty) continue;
      if (candidate.albumId != null) {
        final idKey = (candidate.dataSource, candidate.albumId);
        if (!seenIds.add(idKey)) continue;
      }
      deduped.add(candidate);
    }

    GhostAlbumMatch score(GhostAlbumCandidate candidate) {
      final assignment = assignTracks(
        items,
        candidate.tracks,
        sourceCount: sourceCount,
        includeArtist: candidate.isVariousArtists,
      );
      final scoring = scoreAlbumCandidate(
        localArtist: localArtist,
        localAlbum: localAlbum,
        localYear: localYear,
        localAlbumId: localAlbumId,
        localDataSource: localDataSource,
        candidate: candidate,
        pairs: assignment.pairs,
        missingCount: assignment.extraTracks.length,
        unmatchedCount: assignment.extraItems.length,
        sourceCount: sourceCount,
      );
      return GhostAlbumMatch(
        candidate: candidate,
        distance: scoring.distance,
        assignment: assignment,
        scoring: scoring,
      );
    }

    // ID-consensus fast path: the files already agree on one album ID
    // — don't re-derive what is already known. Returns immediately
    // only when that match is strong (Beets `tag_album`).
    if (idConsensus &&
        existingAlbumId != null &&
        existingAlbumId.isNotEmpty) {
      final byId = deduped.where((c) => c.albumId == existingAlbumId);
      if (byId.isNotEmpty) {
        final match = score(byId.first);
        if (recommend([match]) == GhostRecommendation.strong) {
          return GhostMatchProposal(
            matches: [match],
            recommendation: GhostRecommendation.strong,
            usedIdFastPath: true,
          );
        }
      }
    }

    final scored = deduped.map(score).toList();
    scored.sort((a, b) => a.distance.distance.compareTo(b.distance.distance));
    return GhostMatchProposal(
      matches: scored,
      recommendation: recommend(scored),
    );
  }

  /// Singleton-track match (Beets `tag_item` shape).
  GhostTrackProposal matchTrack({
    required GhostMatchItem item,
    required List<GhostTrackCandidate> candidates,
    int sourceCount = 1,
  }) {
    final scored = <GhostTrackMatch>[
      for (final candidate in candidates)
        GhostTrackMatch(
          candidate: candidate,
          distance: trackDistance(
            item,
            candidate,
            includeArtist: true,
            sourceCount: sourceCount,
          ),
        ),
    ];
    scored.sort((a, b) => a.distance.distance.compareTo(b.distance.distance));
    return GhostTrackProposal(
      matches: scored,
      recommendation: recommendTracks(scored),
    );
  }

  /// Prompt options for the current outcome: the no-match five when
  /// there are no candidates or the recommendation is none, otherwise
  /// the Apply / More / Skip / As-is choice set.
  List<Enum> promptOptionsFor(GhostMatchProposal proposal) {
    if (proposal.matches.isEmpty ||
        proposal.recommendation == GhostRecommendation.none) {
      return GhostNoMatchPromptOption.values;
    }
    return GhostChoicePromptOption.values;
  }

  /// Layer 2 of the no-match discipline: apply the session's
  /// `none_rec_action` and record the outcome in the import log.
  /// `ask` records nothing — the user has not decided yet.
  GhostNoMatchOutcome resolveNoMatch(
    GhostNoMatchAction action, {
    required GhostImportLog log,
    required String label,
  }) {
    switch (action) {
      case GhostNoMatchAction.skip:
        log.recordSkip(label: label);
        return const GhostNoMatchOutcome(
          action: GhostNoMatchAction.skip,
          skipImport: true,
          importAsIs: false,
          promptUser: false,
          logAction: 'skip',
        );
      case GhostNoMatchAction.asIs:
        log.recordAsIs(label: label);
        return const GhostNoMatchOutcome(
          action: GhostNoMatchAction.asIs,
          skipImport: false,
          importAsIs: true,
          promptUser: false,
          logAction: 'asis',
        );
      case GhostNoMatchAction.ask:
        return const GhostNoMatchOutcome(
          action: GhostNoMatchAction.ask,
          skipImport: false,
          importAsIs: false,
          promptUser: true,
          logAction: 'ask',
        );
    }
  }
}
