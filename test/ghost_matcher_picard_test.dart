// GhostMatcher Picard additions — tri-state best-match decision,
// length score / mismatch penalty, same-title discriminator, and the
// PICARD-3527 / PICARD-3537 change-confidence rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/services/ghost_matcher.dart';

const _candidate = GhostAlbumCandidate(
  albumId: 'mb-1',
  artist: 'SAMPLE ARTIST',
  album: 'SAMPLE ALBUM',
  albumArtist: 'SAMPLE ARTIST',
  tracks: [
    GhostTrackCandidate(title: 'Neon Rain', index: 1),
  ],
);

GhostAlbumMatch _matchWithDistance(double distValue) {
  final dist = GhostDistance();
  if (distValue > 0.0) dist.add('artist', distValue);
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
      missingCount: 0,
      unmatchedCount: 0,
    ),
  );
}

const _fullFile = GhostMatchItem(
  title: 'Neon Rain',
  artist: 'SAMPLE ARTIST',
  album: 'SAMPLE ALBUM',
  albumArtist: 'SAMPLE ARTIST',
  trackNo: 1,
  discNo: 1,
  durationMs: 180000,
  year: 2024,
);

const _fullTrack = GhostTrackCandidate(
  title: 'Neon Rain',
  artist: 'SAMPLE ARTIST',
  index: 1,
  medium: 1,
  lengthSeconds: 180.0,
);

const _fullAlbum = GhostAlbumCandidate(
  albumId: 'mb-1',
  artist: 'SAMPLE ARTIST',
  album: 'SAMPLE ALBUM',
  albumArtist: 'SAMPLE ARTIST',
  year: 2024,
  tracks: [_fullTrack],
);

void main() {
  group('ghostDecideBestMatch tri-state', () {
    test('clear winner is confident', () {
      final verdict = ghostDecideBestMatch([
        _matchWithDistance(0.01),
        _matchWithDistance(0.5),
      ]);
      expect(verdict.reason, GhostMatchReason.confident);
      expect(verdict.isMatch, isTrue);
      expect(verdict.similarity, closeTo(0.99, 0.0001));
    });

    test('a race inside the margin is ambiguous but still returns best', () {
      final verdict = ghostDecideBestMatch([
        _matchWithDistance(0.01),
        _matchWithDistance(0.02),
      ]);
      expect(verdict.reason, GhostMatchReason.ambiguous);
      expect(verdict.isMatch, isTrue);
      expect(verdict.match, isNotNull);
    });

    test('a lone candidate above the floor is confident', () {
      final verdict = ghostDecideBestMatch([_matchWithDistance(0.01)]);
      expect(verdict.reason, GhostMatchReason.confident);
    });

    test('best below the floor returns no match', () {
      final verdict = ghostDecideBestMatch([
        _matchWithDistance(0.3),
        _matchWithDistance(0.4),
      ]);
      expect(verdict.reason, GhostMatchReason.belowFloor);
      expect(verdict.isMatch, isFalse);
      expect(verdict.match, isNull);
      expect(verdict.similarity, 0.0);
    });

    test('empty list is below floor', () {
      final verdict = ghostDecideBestMatch([]);
      expect(verdict.reason, GhostMatchReason.belowFloor);
      expect(verdict.isMatch, isFalse);
    });

    test('floor and margin are honoured when overridden', () {
      final verdict = ghostDecideBestMatch(
        [_matchWithDistance(0.2)],
        floorSimilarity: 0.9,
      );
      expect(verdict.reason, GhostMatchReason.belowFloor);
    });
  });

  group('ghostLengthScore', () {
    test('difference inside the grace scores 1.0', () {
      expect(ghostLengthScore(100000, 101000), 1.0);
      expect(ghostLengthScore(100000, 100000), 1.0);
    });

    test('degrades linearly to 0 at the 30 s threshold', () {
      expect(ghostLengthScore(100000, 130000), closeTo(0.0666, 0.001));
      expect(ghostLengthScore(100000, 200000), 0.0);
    });

    test('missing length scores 0.0', () {
      expect(ghostLengthScore(null, 100000), 0.0);
      expect(ghostLengthScore(100000, null), 0.0);
    });
  });

  group('ghostLengthMismatchPenalty', () {
    test('small differences and missing lengths cost nothing', () {
      expect(ghostLengthMismatchPenalty(100000, 130000), 1.0);
      expect(ghostLengthMismatchPenalty(null, 100000), 1.0);
      expect(ghostLengthMismatchPenalty(0, 100000), 1.0);
    });

    test('ramps from 1.0 at 60 s toward the 0.3 floor at 10 min', () {
      expect(
        ghostLengthMismatchPenalty(100000, 400000),
        closeTo(0.6888, 0.001),
      );
      expect(ghostLengthMismatchPenalty(100000, 1000000), closeTo(0.3, 0.0001));
    });
  });

  group('ghostDiscriminatorPenalty', () {
    test('same title plus different artist costs 0.6', () {
      expect(
        ghostDiscriminatorPenalty(
          titleSimilarity: 0.9,
          artistSimilarity: 0.3,
        ),
        0.6,
      );
    });

    test('plus a track-count mismatch costs 0.5', () {
      expect(
        ghostDiscriminatorPenalty(
          titleSimilarity: 0.9,
          artistSimilarity: 0.3,
          trackCountSimilarity: 0.2,
        ),
        0.5,
      );
    });

    test('no penalty when the title or the artist agrees', () {
      expect(
        ghostDiscriminatorPenalty(
          titleSimilarity: 0.9,
          artistSimilarity: 0.5,
        ),
        1.0,
      );
      expect(
        ghostDiscriminatorPenalty(
          titleSimilarity: 0.7,
          artistSimilarity: 0.3,
        ),
        1.0,
      );
    });
  });

  group('ghostChangeConfidence (PICARD-3527 / PICARD-3537)', () {
    test('identical file and candidate score a perfect 1.0', () {
      final result = ghostChangeConfidence(
        file: _fullFile,
        track: _fullTrack,
        album: _fullAlbum,
      );
      expect(result.score, 1.0);
      expect(result.pureAddition, isFalse);
      expect(result.conflicts, isEmpty);
    });

    test('PICARD-3537: minimally tagged file is enrichment, not a bad match', () {
      const minimalFile = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: '',
      );
      final result = ghostChangeConfidence(
        file: minimalFile,
        track: _fullTrack,
        album: _fullAlbum,
      );
      expect(result.score, GhostMatcherDefaults.addedTagsCeiling);
      expect(result.pureAddition, isTrue);
      expect(result.conflicts, isEmpty);
    });

    test('PICARD-3527: sub-second duration jitter does not change the score', () {
      const jittered = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        trackNo: 1,
        discNo: 1,
        durationMs: 180800,
        year: 2024,
      );
      final result = ghostChangeConfidence(
        file: jittered,
        track: _fullTrack,
        album: _fullAlbum,
      );
      expect(result.score, 1.0);
    });

    test('a gross length mismatch multiplies the score instead', () {
      const longTrack = GhostTrackCandidate(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        index: 1,
        medium: 1,
        lengthSeconds: 300.0,
      );
      final result = ghostChangeConfidence(
        file: _fullFile,
        track: longTrack,
        album: _fullAlbum,
      );
      expect(result.score, closeTo(0.9222, 0.001));
      expect(result.conflicts, isEmpty);
    });

    test('a genuine title conflict lowers the score and is named', () {
      const wrongTitle = GhostMatchItem(
        title: 'Blue Static',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        trackNo: 1,
        discNo: 1,
        durationMs: 180000,
        year: 2024,
      );
      final result = ghostChangeConfidence(
        file: wrongTitle,
        track: _fullTrack,
        album: _fullAlbum,
      );
      expect(result.score, lessThan(1.0));
      expect(result.conflicts, contains('track_title'));
      expect(result.pureAddition, isFalse);
    });

    test('track-number and year conflicts are named', () {
      const wrongNumbers = GhostMatchItem(
        title: 'Neon Rain',
        artist: 'SAMPLE ARTIST',
        album: 'SAMPLE ALBUM',
        albumArtist: 'SAMPLE ARTIST',
        trackNo: 7,
        discNo: 1,
        durationMs: 180000,
        year: 1999,
      );
      final result = ghostChangeConfidence(
        file: wrongNumbers,
        track: _fullTrack,
        album: _fullAlbum,
      );
      expect(result.conflicts, containsAll(['track_index', 'year']));
    });
  });
}
