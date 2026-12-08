// GhostMatcher tests — Beets-ported weighted Distance matching.
// Covers string distance, Distance weights/thresholds, the pure-Dart
// Hungarian assignment (incl. the greedy-trap case), Recommendation
// tiers + gap test + downgrade caps, the ID-consensus fast path,
// multi-source penalty, VA handling, and the 3-layer no-match
// discipline (incl. the NO_CATALOG_MATCH pin to SentinelStore).
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/ghost_matcher.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const _item = GhostMatchItem(
  title: 'Neon Rain',
  artist: 'SAMPLE ARTIST',
  album: 'SAMPLE ALBUM',
  albumArtist: 'SAMPLE ARTIST',
  trackNo: 1,
  discNo: 1,
);

const _candidate = GhostAlbumCandidate(
  albumId: 'mb-1',
  artist: 'SAMPLE ARTIST',
  album: 'SAMPLE ALBUM',
  albumArtist: 'SAMPLE ARTIST',
  tracks: [
    GhostTrackCandidate(title: 'Neon Rain', index: 1),
  ],
);

GhostAlbumMatch _matchWithDistance(
  double distValue, {
  Set<String> penaltyKeys = const {},
}) {
  final dist = GhostDistance();
  if (penaltyKeys.contains('missing_tracks')) {
    dist.add('missing_tracks', 1.0);
    for (var i = 0; i < 12; i++) {
      dist.add('tracks', 0.0);
    }
  } else if (distValue > 0.0) {
    dist.add('artist', distValue);
  }
  return GhostAlbumMatch(
    candidate: _candidate,
    distance: dist,
    assignment: const GhostTrackAssignment(
      pairs: [],
      extraItems: [],
      extraTracks: [],
    ),
    scoring: GhostAlbumScoring(
      distance: dist,
      trackDistances: const {},
      missingCount: penaltyKeys.contains('missing_tracks') ? 1 : 0,
      unmatchedCount: 0,
    ),
  );
}

class _StubWorld extends GhostWorld {
  @override
  int get currentTab => 0;
  @override
  bool get hasMedia => false;
  @override
  bool get isPlaying => false;
  @override
  String get nowTitle => '';
  @override
  String get nowArtist => '';
  @override
  int get queueLength => 0;
  @override
  bool get shuffle => false;
  @override
  String get repeat => 'off';
  @override
  bool get currentIsFavorite => false;
  @override
  Future<List<GhostTrack>> library() async => const [];
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  void next() {}
  @override
  void previous() {}
  @override
  void setShuffle(bool on) {}
  @override
  void setRepeat(String mode) {}
  @override
  void setSleepMinutes(int minutes) {}
  @override
  void setSleepAtEndOfTrack(bool on) {}
  @override
  Future<void> playTracks(List<GhostTrack> tracks, {bool shuffle = false}) async {}
  @override
  Future<void> queueTracks(List<GhostTrack> tracks, {bool next = false}) async {}
  @override
  Future<List<GhostTrack>> favorites() async => const [];
  @override
  Future<void> clearQueueExceptCurrent() async {}
  @override
  void openTab(int index) {}
  @override
  void openPlayer() {}
  @override
  void openEq() {}
  @override
  void openPlaybackEngine() {}
  @override
  void openSettings() {}
  @override
  void grab(String url) {}
  @override
  bool forgeCurrent() => false;
  @override
  bool toggleFavoriteCurrent() => false;
  @override
  Future<bool> openUrl(String url) async => false;
  @override
  Future<bool> openWebPage(String url, String title) async => false;
}

void main() {
  const matcher = GhostMatcher();

  group('ghostStringDistance', () {
    test('identical strings score 0', () {
      expect(ghostStringDistance('Neon Rain', 'Neon Rain'), 0.0);
      expect(ghostStringDistance('neon rain', 'NEON RAIN'), 0.0);
    });

    test('trailing "the" is equivalent', () {
      expect(ghostStringDistance('The Beatles', 'Beatles, The'), 0.0);
      expect(ghostStringDistance('Something, The', 'The Something'), 0.0);
    });

    test('(EP|single) is ignored entirely', () {
      expect(ghostStringDistance('Song (EP)', 'Song'), 0.0);
      expect(ghostStringDistance('Song [single]', 'Song'), 0.0);
    });

    test('feat material is discounted, not full price', () {
      final d = ghostStringDistance('Song (feat. X)', 'Song');
      expect(d, greaterThan(0.0));
      expect(d, lessThan(0.2));
    });

    test('ampersand becomes "and"', () {
      expect(ghostStringDistance('R&B', 'R and B'), 0.0);
    });

    test('diacritics fold to ASCII', () {
      expect(ghostStringDistance('Björk', 'Bjork'), 0.0);
      expect(ghostStringDistance('Beyoncé', 'Beyonce'), 0.0);
    });

    test('null handling is Beets-faithful', () {
      expect(ghostStringDistance(null, null), 0.0);
      expect(ghostStringDistance(null, 'x'), 1.0);
      expect(ghostStringDistance('x', null), 1.0);
      expect(ghostStringDistance('', ''), 0.0);
    });

    test('unrelated strings score high (Levenshtein / max length)', () {
      // 'neonrain' vs 'zebraquilt': edit distance 7 over max length 10.
      expect(ghostStringDistance('Neon Rain', 'Zebra Quilt'), closeTo(0.7, 1e-9));
    });
  });

  group('GhostDistance', () {
    test('weights: an ID mismatch dominates free text', () {
      final dist = GhostDistance();
      dist.add('album_id', 1.0);
      dist.add('artist', 0.0);
      dist.add('album', 0.0);
      dist.add('track_title', 0.0);
      // raw 5.0 / max (5+3+3+3) = 5/14.
      expect(dist.distance, closeTo(5 / 14, 1e-9));
      expect(dist['album_id'], closeTo(5 / 14, 1e-9));
    });

    test('empty distance is 0', () {
      expect(GhostDistance().distance, 0.0);
      expect(GhostDistance().maxDistance, 0.0);
    });

    test('items() lists worst first, zeroes omitted', () {
      final dist = GhostDistance();
      dist.add('artist', 0.2);
      dist.add('album', 0.8);
      dist.add('year', 0.0);
      final items = dist.items();
      expect(items.map((e) => e.$1).toList(), ['album', 'artist']);
      expect(dist.genericPenaltyKeys, ['album', 'artist']);
    });

    test('add() rejects out-of-range penalties', () {
      expect(() => GhostDistance().add('artist', 1.5), throwsArgumentError);
      expect(() => GhostDistance().add('artist', -0.1), throwsArgumentError);
    });

    test('addRatio clamps to the max (track-length grace shape)', () {
      final dist = GhostDistance();
      dist.addRatio('track_length', -5.0, 30.0);
      expect(dist.distance, 0.0);
      final over = GhostDistance();
      over.addRatio('track_length', 45.0, 30.0);
      expect(over.distance, 1.0);
    });
  });

  group('trackDistance', () {
    test('length within grace scores 0', () {
      const item = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        durationMs: 205000,
      );
      const track = GhostTrackCandidate(
        title: 'Neon Rain',
        index: 1,
        lengthSeconds: 200.0,
      );
      expect(matcher.trackDistance(item, track).distance, 0.0);
    });

    test('length beyond grace is a capped ratio', () {
      const item = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        durationMs: 200000,
      );
      const track = GhostTrackCandidate(
        title: 'Neon Rain',
        index: 1,
        lengthSeconds: 225.0,
      );
      // diff 25s - 10s grace = 15s; 15/30 = 0.5 on track_length (w 2.0);
      // track_title 0 (w 3.0) -> distance 1.0/5.0 = 0.2.
      final dist = matcher.trackDistance(item, track);
      expect(dist['track_length'], closeTo(0.2, 1e-9));
      expect(dist.distance, closeTo(0.2, 1e-9));
    });

    test('track index tolerates per-disc vs per-release numbering', () {
      const item = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        trackNo: 3,
      );
      const byRelease = GhostTrackCandidate(
        title: 'Neon Rain',
        index: 14,
        mediumIndex: 3,
      );
      expect(
        matcher.trackDistance(item, byRelease)['track_index'],
        0.0,
      );
      const wrong = GhostTrackCandidate(
        title: 'Neon Rain',
        index: 14,
        mediumIndex: 5,
      );
      expect(
        matcher.trackDistance(item, wrong)['track_index'],
        greaterThan(0.0),
      );
    });
  });

  group('solveAssignment (pure-Dart Hungarian)', () {
    test('beats greedy on the classic trap matrix', () {
      // Greedy row-major: A->X (0.1), B->Y (0.9) = 1.0.
      // Optimal: A->Y (0.2), B->X (0.15) = 0.35.
      final assignment = solveAssignment([
        [0.1, 0.2],
        [0.15, 0.9],
      ]);
      expect(assignment, [1, 0]);
    });

    test('rectangular: extra item left unassigned', () {
      final assignment = solveAssignment([
        [0.1, 0.5],
        [0.2, 0.3],
        [0.4, 0.1],
      ]);
      expect(assignment, [0, -1, 1]);
    });

    test('rectangular: extra track left unassigned', () {
      final assignment = solveAssignment([
        [0.1, 0.9, 0.8],
        [0.7, 0.2, 0.6],
      ]);
      expect(assignment, [0, 1]);
    });

    test('empty inputs', () {
      expect(solveAssignment([]), isEmpty);
      expect(solveAssignment([[], []]), [-1, -1]);
    });
  });

  group('assignTracks', () {
    test('optimal pairing with extras sorted deterministically', () {
      const items = [
        GhostMatchItem(title: 'Alpha', artist: 'A', album: 'L', trackNo: 1),
        GhostMatchItem(title: 'Beta', artist: 'A', album: 'L', trackNo: 2),
        GhostMatchItem(title: 'Gamma', artist: 'A', album: 'L', trackNo: 3),
      ];
      const tracks = [
        GhostTrackCandidate(title: 'Alpha', index: 1),
        GhostTrackCandidate(title: 'Beta', index: 2),
      ];
      final result = matcher.assignTracks(items, tracks);
      expect(result.pairs.length, 2);
      expect(result.extraItems.map((i) => i.title), ['Gamma']);
      expect(result.extraTracks, isEmpty);
    });
  });

  group('recommend', () {
    test('empty -> none', () {
      expect(matcher.recommend([]), GhostRecommendation.none);
    });

    test('distance 0 -> strong; 0.2 -> medium', () {
      expect(
        matcher.recommend([_matchWithDistance(0.0)]),
        GhostRecommendation.strong,
      );
      expect(
        matcher.recommend([_matchWithDistance(0.2)]),
        GhostRecommendation.medium,
      );
    });

    test('single mediocre candidate -> low', () {
      expect(
        matcher.recommend([_matchWithDistance(0.5)]),
        GhostRecommendation.low,
      );
    });

    test('gap test: close rivals -> none, distant rival -> low', () {
      expect(
        matcher.recommend([
          _matchWithDistance(0.5),
          _matchWithDistance(0.55),
        ]),
        GhostRecommendation.none,
      );
      expect(
        matcher.recommend([
          _matchWithDistance(0.5),
          _matchWithDistance(0.8),
        ]),
        GhostRecommendation.low,
      );
    });

    test('missing tracks cap a near-perfect match at medium', () {
      // distance ~0.036 (< 0.04 strong) but missing_tracks present.
      final match = _matchWithDistance(0.0, penaltyKeys: {'missing_tracks'});
      expect(match.distance.distance, lessThan(0.04));
      expect(matcher.recommend([match]), GhostRecommendation.medium);
    });
  });

  group('matchAlbum', () {
    test('identical candidate wins strong', () {
      const other = GhostAlbumCandidate(
        albumId: 'mb-2',
        artist: 'OTHER BAND',
        album: 'OTHER ALBUM',
        albumArtist: 'OTHER BAND',
        tracks: [GhostTrackCandidate(title: 'Other Song', index: 1)],
      );
      final proposal = matcher.matchAlbum(
        items: [_item],
        candidates: [other, _candidate],
      );
      expect(proposal.best?.candidate.albumId, 'mb-1');
      expect(proposal.recommendation, GhostRecommendation.strong);
      expect(proposal.matches.first.distance.distance, 0.0);
    });

    test('missing tracks cap the recommendation at medium', () {
      final items = [
        for (var i = 1; i <= 10; i++)
          GhostMatchItem(
            title: 'Track $i',
            artist: 'SAMPLE ARTIST',
            album: 'SAMPLE ALBUM',
            albumArtist: 'SAMPLE ARTIST',
            trackNo: i,
          ),
      ];
      final candidate = GhostAlbumCandidate(
        albumId: 'mb-1',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        tracks: [
          for (var i = 1; i <= 11; i++)
            GhostTrackCandidate(title: 'Track $i', index: i),
        ],
      );
      final proposal = matcher.matchAlbum(items: items, candidates: [candidate]);
      expect(proposal.best!.distance.distance, lessThan(0.04));
      expect(proposal.best!.scoring.missingCount, 1);
      expect(proposal.recommendation, GhostRecommendation.medium);
    });

    test('ID-consensus fast path returns without competition', () {
      const itemWithId = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        trackNo: 1,
        albumId: 'mb-1',
      );
      const rival = GhostAlbumCandidate(
        albumId: 'mb-2',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        tracks: [GhostTrackCandidate(title: 'Neon Rain', index: 1)],
      );
      final fast = matcher.matchAlbum(
        items: [itemWithId],
        candidates: [rival, _candidate],
        existingAlbumId: 'mb-1',
        idConsensus: true,
      );
      expect(fast.usedIdFastPath, isTrue);
      expect(fast.matches.length, 1);
      expect(fast.recommendation, GhostRecommendation.strong);

      final full = matcher.matchAlbum(
        items: [itemWithId],
        candidates: [rival, _candidate],
        existingAlbumId: 'mb-1',
        idConsensus: false,
      );
      expect(full.usedIdFastPath, isFalse);
      expect(full.matches.length, 2);
    });

    test('zero-track candidates dropped; (source, id) deduped', () {
      const empty = GhostAlbumCandidate(
        albumId: 'mb-9',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        tracks: [],
      );
      const dup = GhostAlbumCandidate(
        albumId: 'mb-1',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        dataSource: 'musicbrainz',
        tracks: [GhostTrackCandidate(title: 'Neon Rain', index: 1)],
      );
      const dup2 = GhostAlbumCandidate(
        albumId: 'mb-1',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        dataSource: 'musicbrainz',
        tracks: [GhostTrackCandidate(title: 'Neon Rain', index: 1)],
      );
      final proposal = matcher.matchAlbum(
        items: [_item],
        candidates: [empty, dup, dup2],
      );
      expect(proposal.matches.length, 1);
    });

    test('data-source mismatch costs confidence (Beets add_data_source)', () {
      // Item already carries a source: a candidate from another source
      // is penalized whenever the sources differ, whatever the count.
      const sourcedItem = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        trackNo: 1,
        dataSource: 'musicbrainz',
      );
      const sameSource = GhostAlbumCandidate(
        albumId: 'mb-1',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        dataSource: 'musicbrainz',
        tracks: [GhostTrackCandidate(title: 'Neon Rain', index: 1)],
      );
      const otherSource = GhostAlbumCandidate(
        albumId: 'mb-2',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        dataSource: 'discogs',
        tracks: [GhostTrackCandidate(title: 'Neon Rain', index: 1)],
      );
      final multi = matcher.matchAlbum(
        items: [sourcedItem],
        candidates: [otherSource, sameSource],
        sourceCount: 2,
      );
      expect(multi.matches.first.candidate.albumId, 'mb-1');
      expect(
        multi.matches.last.distance.distance,
        greaterThan(multi.matches.first.distance.distance),
      );

      // Item carries no source: the penalty only applies when more
      // than one source exists — and then it hits every candidate
      // equally, so the ranking is unchanged.
      const unsourcedItem = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        trackNo: 1,
      );
      final oneSource = matcher.matchAlbum(
        items: [unsourcedItem],
        candidates: [otherSource, sameSource],
        sourceCount: 1,
      );
      expect(oneSource.matches.first.distance.distance, 0.0);
      expect(oneSource.matches.last.distance.distance, 0.0);
      final twoSources = matcher.matchAlbum(
        items: [unsourcedItem],
        candidates: [otherSource, sameSource],
        sourceCount: 2,
      );
      expect(
        twoSources.matches.first.distance.distance,
        twoSources.matches.last.distance.distance,
      );
      expect(twoSources.matches.first.distance.distance, greaterThan(0.0));
    });

    test('various-artists releases skip the album artist penalty', () {
      const vaItem = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SOMEONE',
        album: 'COMPILATION',
        albumArtist: '',
        trackNo: 1,
      );
      const vaCandidate = GhostAlbumCandidate(
        albumId: 'mb-va',
        artist: 'Various Artists',
        album: 'COMPILATION',
        albumArtist: 'Various Artists',
        tracks: [
          GhostTrackCandidate(title: 'Neon Rain', artist: 'SOMEONE', index: 1),
        ],
      );
      final proposal = matcher.matchAlbum(
        items: [vaItem],
        candidates: [vaCandidate],
      );
      expect(proposal.best!.distance.distance, 0.0);
      expect(proposal.recommendation, GhostRecommendation.strong);
    });

    test('no candidates -> none', () {
      final proposal = matcher.matchAlbum(items: [_item], candidates: []);
      expect(proposal.recommendation, GhostRecommendation.none);
      expect(proposal.matches, isEmpty);
    });
  });

  group('matchTrack', () {
    test('singleton ranks by distance', () {
      const near = GhostTrackCandidate(title: 'Neon Rain', index: 1);
      const far = GhostTrackCandidate(title: 'Zebra Quilt', index: 2);
      final proposal = matcher.matchTrack(
        item: _item,
        candidates: [far, near],
      );
      expect(proposal.best?.candidate.title, 'Neon Rain');
      expect(proposal.recommendation, GhostRecommendation.strong);
    });
  });

  group('no-match discipline', () {
    test('zero candidates offer only the five no-match options', () {
      final proposal = matcher.matchAlbum(items: [_item], candidates: []);
      final options = matcher.promptOptionsFor(proposal);
      expect(options, [
        GhostNoMatchPromptOption.skip,
        GhostNoMatchPromptOption.asIs,
        GhostNoMatchPromptOption.manualSearch,
        GhostNoMatchPromptOption.manualId,
        GhostNoMatchPromptOption.rescan,
      ]);
    });

    test('a usable recommendation offers Apply / More / Skip / As-is', () {
      final proposal = matcher.matchAlbum(
        items: [_item],
        candidates: [_candidate],
      );
      expect(matcher.promptOptionsFor(proposal), [
        GhostChoicePromptOption.apply,
        GhostChoicePromptOption.moreCandidates,
        GhostChoicePromptOption.skip,
        GhostChoicePromptOption.asIs,
      ]);
    });

    test('skip records a skip in the import log', () {
      final log = GhostImportLog();
      final outcome = matcher.resolveNoMatch(
        GhostNoMatchAction.skip,
        log: log,
        label: 'SAMPLE ALBUM',
      );
      expect(outcome.skipImport, isTrue);
      expect(outcome.importAsIs, isFalse);
      expect(outcome.promptUser, isFalse);
      expect(log.entries.length, 1);
      expect(log.entries.first.action, 'skip');
      expect(log.entries.first.label, 'SAMPLE ALBUM');
    });

    test('as-is imports with the NO_CATALOG_MATCH mark and logs it', () {
      final log = GhostImportLog();
      final outcome = matcher.resolveNoMatch(
        GhostNoMatchAction.asIs,
        log: log,
        label: 'SAMPLE ALBUM',
      );
      expect(outcome.importAsIs, isTrue);
      expect(outcome.skipImport, isFalse);
      expect(
        GhostNoMatchOutcome.noCatalogMatchMark,
        SentinelUncompletableReason.noCatalogMatch,
      );
      expect(log.entries.length, 1);
      expect(log.entries.first.action, 'asis');
      expect(log.entries.first.toJson()['label'], 'SAMPLE ALBUM');
    });

    test('ask prompts and records nothing yet', () {
      final log = GhostImportLog();
      final outcome = matcher.resolveNoMatch(
        GhostNoMatchAction.ask,
        log: log,
        label: 'SAMPLE ALBUM',
      );
      expect(outcome.promptUser, isTrue);
      expect(log.entries, isEmpty);
    });
  });

  group('GhostBrain wiring', () {
    test('matchAlbumCandidates delegates to the matcher', () {
      final brain = GhostBrain(_StubWorld());
      final proposal = brain.matchAlbumCandidates(
        const [
          GhostTrack(
            path: '/sample/neon-rain.flac',
            title: 'Neon Rain',
            artist: 'SAMPLE ARTIST',
            album: 'SAMPLE ALBUM',
            trackNo: 1,
          ),
        ],
        [_candidate],
      );
      expect(proposal.best?.candidate.albumId, 'mb-1');
      expect(proposal.recommendation, GhostRecommendation.strong);
    });
  });
}
