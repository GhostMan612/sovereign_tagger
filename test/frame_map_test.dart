// Kid3FrameMap tests — the 49-row unified cross-format frame table
// (lib/core/frame_map.dart, ported from Kid3's handbook table).
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/frame_map.dart';
import 'package:sovereign_tagger/core/tag_io.dart';

void main() {
  test('table has exactly 49 rows with unique unified names', () {
    expect(Kid3FrameMap.rows.length, 49);
    final names = Kid3FrameMap.rows.map((r) => r.unified).toList();
    expect(names.toSet().length, names.length);
  });

  test('Sentinel must-haves are exactly the nine locked fields', () {
    final mustHaves = Kid3FrameMap.rows
        .where((r) => r.sentinelMustHave)
        .map((r) => r.unified)
        .toSet();
    expect(mustHaves, {
      'Title',
      'Artist',
      'Album',
      'Date',
      'Track Number',
      'Genre',
      'Album Artist',
      'Lyrics',
      'Picture',
    });
  });

  test('every row has a Vorbis and an ID3v2.4 mapping', () {
    for (final row in Kid3FrameMap.rows) {
      expect(row.vorbis, isNotNull, reason: '${row.unified} vorbis');
      expect(row.id3v24, isNotNull, reason: '${row.unified} id3v24');
    }
  });

  test('ID3v2.3 vs v2.4 splits follow the versioned frames', () {
    expect(Kid3FrameMap.frameId('Date', FrameFormat.id3v23), 'TYER');
    expect(Kid3FrameMap.frameId('Date', FrameFormat.id3v24), 'TDRC');
    expect(Kid3FrameMap.frameId('Original Date', FrameFormat.id3v23), 'TORY');
    expect(Kid3FrameMap.frameId('Original Date', FrameFormat.id3v24), 'TDOR');
    expect(Kid3FrameMap.frameId('Arranger', FrameFormat.id3v23), 'IPLS');
    expect(Kid3FrameMap.frameId('Arranger', FrameFormat.id3v24), 'TIPL');
    expect(Kid3FrameMap.frameId('Performer', FrameFormat.id3v23), 'IPLS');
    expect(Kid3FrameMap.frameId('Performer', FrameFormat.id3v24), 'TMCL');
  });

  test('v2.4-only frames have no v2.3 home', () {
    final noV23 =
        Kid3FrameMap.rows.where((r) => r.id3v23 == null).map((r) => r.unified).toSet();
    expect(noV23, {'Encoding Time', 'Mood', 'Release Date', 'Subtitle'});
    for (final name in noV23) {
      expect(Kid3FrameMap.frameId(name, FrameFormat.id3v24), isNotNull);
    }
  });

  test('IPLS collision rows are the only lossy rows', () {
    final lossy = Kid3FrameMap.rows
        .where((r) => r.lossyOnRoundTrip)
        .map((r) => r.unified)
        .toSet();
    expect(lossy, {'Arranger', 'Performer'});
    expect(Kid3FrameMap.isLossy('Arranger', FrameFormat.id3v23), isTrue);
    expect(Kid3FrameMap.isLossy('Performer', FrameFormat.id3v24), isTrue);
    expect(Kid3FrameMap.isLossy('Title', FrameFormat.id3v23), isFalse);
    expect(Kid3FrameMap.isLossy('Mood', FrameFormat.id3v24), isFalse);
    expect(Kid3FrameMap.isLossy('Mood', FrameFormat.id3v23), isTrue);
  });

  test('TIT1 maps to Work, GRP1 to Grouping (Kid3 choice)', () {
    expect(Kid3FrameMap.frameId('Work', FrameFormat.id3v23), 'TIT1');
    expect(Kid3FrameMap.frameId('Grouping', FrameFormat.id3v23), 'GRP1');
  });

  test('TXXX description frames carry their description', () {
    expect(Kid3FrameMap.frameId('Catalog Number', FrameFormat.id3v23),
        'TXXX:CATALOGNUMBER');
    expect(Kid3FrameMap.frameId('Release Country', FrameFormat.id3v24),
        'TXXX:RELEASECOUNTRY');
  });

  test('Vorbis column spot checks', () {
    expect(Kid3FrameMap.frameId('Encoded-by', FrameFormat.vorbis), 'ENCODED-BY');
    expect(Kid3FrameMap.frameId('Media', FrameFormat.vorbis), 'SOURCEMEDIA');
    expect(Kid3FrameMap.frameId('Picture', FrameFormat.vorbis),
        'METADATA_BLOCK_PICTURE');
    expect(Kid3FrameMap.frameId('Track Number', FrameFormat.vorbis),
        'TRACKNUMBER');
    expect(Kid3FrameMap.frameId('Album Artist', FrameFormat.vorbis),
        'ALBUMARTIST');
  });

  test('Matroska level suffixes distinguish album from track', () {
    expect(Kid3FrameMap.frameId('Album', FrameFormat.matroska), 'TITLE/50');
    expect(
        Kid3FrameMap.frameId('Album Artist', FrameFormat.matroska), 'ARTIST/50');
    expect(Kid3FrameMap.frameId('Disc Number', FrameFormat.matroska),
        'PART_NUMBER/50');
    expect(Kid3FrameMap.frameId('Track Number', FrameFormat.matroska),
        'PART_NUMBER');
  });

  test('frameId lookups return null for gaps and unknown fields', () {
    expect(Kid3FrameMap.frameId('Album Artist', FrameFormat.riff), isNull);
    expect(Kid3FrameMap.frameId('Lyrics', FrameFormat.riff), isNull);
    expect(Kid3FrameMap.frameId('Picture', FrameFormat.riff), isNull);
    expect(Kid3FrameMap.frameId('Title', FrameFormat.mp4), '©nam');
    expect(Kid3FrameMap.frameId('No Such Field', FrameFormat.mp4), isNull);
    expect(Kid3FrameMap.byUnifiedName('No Such Field'), isNull);
  });

  test('TagIO keys bridge to rows, except PRODUCER which has no Kid3 row',
      () {
    for (final key in TagIO.editableKeys) {
      if (key == 'PRODUCER') {
        expect(Kid3FrameMap.byTagIoKey(key), isNull,
            reason: 'PRODUCER has no Kid3 unified field');
        continue;
      }
      expect(Kid3FrameMap.byTagIoKey(key), isNotNull, reason: key);
    }
    expect(Kid3FrameMap.byTagIoKey('TRACK')?.unified, 'Track Number');
    expect(Kid3FrameMap.byTagIoKey('TRACK_TOTAL')?.unified, 'Track Number');
    expect(Kid3FrameMap.byTagIoKey('DISC_NO')?.unified, 'Disc Number');
    expect(Kid3FrameMap.byTagIoKey('DISC_TOTAL')?.unified, 'Disc Number');
    expect(Kid3FrameMap.byTagIoKey('YEAR')?.unified, 'Date');
    expect(Kid3FrameMap.byTagIoKey('ARTWORK_BASE64')?.unified, 'Picture');
  });
}
