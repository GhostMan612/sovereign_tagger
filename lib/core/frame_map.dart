// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// Kid3FrameMap — unified cross-format frame mapping table (49 rows).
//
// Source: Kid3 (KDE/kid3, GPL-2.0-or-later), handbook
// `doc/en/index.docbook:787-905` ("Mapping of Unified Frame Types to
// Various Formats") at master 4796d9cfe6ef84c260e6528b8c933cff93efc69f
// (2026-12-07), re-verified row by row in REA pass 2 (track3-kid3.md §4 D1).
// The table is factual reference data (frame-name correspondences); to the
// extent it is expression it is GPL-2.0-or-later, compatible with this
// repo's GPLv3 via the "or later" clause. No Kid3 C++ was copied — the
// rows are ported as Dart data, fitted to Tagger's tag engine.
//
// Verification status per column (track3-kid3.md §4 D1):
// - Vorbis: FULLY VERIFIED against source
//   (`taglibutils.cpp:92-147` getVorbisNameFromType, pinned by a static
//   assert to the Frame::Type enum).
// - ID3v2.3 / ID3v2.4: VERIFIED for the Sentinel-relevant rows and the
//   frame-id map (`taglibmpegsupport.cpp:497-554`); the remaining ID3 cells
//   are handbook-only and were NOT traced to a write call each.
// - MP4: VERIFIED for the atom table (`taglibmp4support.cpp:74-122`).
// - ASF / RIFF: VERIFIED for the table heads only; remaining cells
//   handbook-only.
// - Matroska: PARTIALLY VERIFIED (target-level mechanism confirmed,
//   `taglibmatroskasupport.cpp:56-69`); most Matroska cells are
//   handbook-only. Confirm the Matroska column against the source before
//   relying on it for writes.
//
// Tagger use today: reference data + lookup for the Forge/id3 path. The
// writer itself still goes through jaudiotagger FieldKeys (Id3Tagger.kt);
// MP4/Vorbis/RIFF/ASF/Matroska writes are a future surface, not this PR.
//
// Deliberate decisions recorded in the rows:
// - TIT1 maps to Work (Kid3); Picard maps GRP1 to grouping instead —
//   Tagger follows Kid3 here (see the Work row note).
// - IPLS is non-bijective in ID3v2.3: one frame carries both Arranger and
//   Performer, and read-back shows both as Arranger. Both rows carry
//   lossyOnRoundTrip=true; Sentinel must-haves only use bijective rows.
// - There is NO year-only field anywhere in the table: Date is a full
//   date in every format (TYER vs TDRC, (c)day, WM/Year, DATE, ICRD,
//   DATE_RECORDED). Sentinel's YEAR must-have is derived from the Date
//   row (first four characters — TagIO already normalizes this way).
//   Whether to store a full date in TDRC or a year-only value is a Glenn
//   decision, NOT settled here.
// - Vorbis picture has two conventions in the wild: METADATA_BLOCK_PICTURE
//   (written here) and COVERART (read back as well — see the Picture row
//   note). Tagger writes METADATA_BLOCK_PICTURE.
// - A leading `!` in Kid3 forces the literal frame name instead of the
//   unified mapping; Tagger's writer should offer the same escape hatch
//   for non-standard frames (not built here).

/// One format column of the Kid3 unified frame table.
enum FrameFormat { id3v23, id3v24, mp4, asf, vorbis, riff, matroska }

/// One row of the Kid3 unified frame table. A null cell means the format
/// has no mapping for this field (a `--` cell in the handbook).
class FrameMapping {
  final String unified;
  final String? id3v23;
  final String? id3v24;
  final String? mp4;
  final String? asf;
  final String? vorbis;
  final String? riff;
  final String? matroska;

  /// True when the row loses data on a write/read round-trip (the ID3v2.3
  /// IPLS Arranger/Performer collision). Sentinel must-haves never use
  /// such a row.
  final bool lossyOnRoundTrip;

  /// True for the nine Sentinel must-have fields (TITLE, ARTIST, ALBUM,
  /// ALBUM_ARTIST, TRACK, YEAR, GENRE, ARTWORK, LYRICS).
  final bool sentinelMustHave;

  /// TagIO.editableKeys that read/write through this row, if any. A row
  /// can serve more than one key (TRCK carries `TRACK` and `TRACK_TOTAL`
  /// as `n/total`; TPOS the same for discs; the Date row serves `YEAR`).
  /// Keys with no Kid3 unified field (e.g. PRODUCER) have no row.
  final List<String> tagIoKeys;

  /// Row-level note (collision, divergence, alternate spelling).
  final String? note;

  const FrameMapping({
    required this.unified,
    this.id3v23,
    this.id3v24,
    this.mp4,
    this.asf,
    this.vorbis,
    this.riff,
    this.matroska,
    this.lossyOnRoundTrip = false,
    this.sentinelMustHave = false,
    this.tagIoKeys = const [],
    this.note,
  });

  String? frameIdFor(FrameFormat format) {
    switch (format) {
      case FrameFormat.id3v23:
        return id3v23;
      case FrameFormat.id3v24:
        return id3v24;
      case FrameFormat.mp4:
        return mp4;
      case FrameFormat.asf:
        return asf;
      case FrameFormat.vorbis:
        return vorbis;
      case FrameFormat.riff:
        return riff;
      case FrameFormat.matroska:
        return matroska;
    }
  }
}

class Kid3FrameMap {
  static const List<FrameMapping> rows = [
    FrameMapping(
      unified: 'Title',
      id3v23: 'TIT2',
      id3v24: 'TIT2',
      mp4: '©nam',
      asf: 'Title',
      vorbis: 'TITLE',
      riff: 'INAM',
      matroska: 'TITLE',
      sentinelMustHave: true,
      tagIoKeys: ['TITLE'],
    ),
    FrameMapping(
      unified: 'Artist',
      id3v23: 'TPE1',
      id3v24: 'TPE1',
      mp4: '©ART',
      asf: 'Author',
      vorbis: 'ARTIST',
      riff: 'IART',
      matroska: 'ARTIST',
      sentinelMustHave: true,
      tagIoKeys: ['ARTIST'],
    ),
    FrameMapping(
      unified: 'Album',
      id3v23: 'TALB',
      id3v24: 'TALB',
      mp4: '©alb',
      asf: 'WM/AlbumTitle',
      vorbis: 'ALBUM',
      riff: 'IPRD',
      matroska: 'TITLE/50',
      sentinelMustHave: true,
      tagIoKeys: ['ALBUM'],
    ),
    FrameMapping(
      unified: 'Comment',
      id3v23: 'COMM',
      id3v24: 'COMM',
      mp4: '©cmt',
      asf: 'Description',
      vorbis: 'COMMENT',
      riff: 'ICMT',
      matroska: 'COMMENT',
      tagIoKeys: ['COMMENT'],
    ),
    FrameMapping(
      unified: 'Date',
      id3v23: 'TYER',
      id3v24: 'TDRC',
      mp4: '©day',
      asf: 'WM/Year',
      vorbis: 'DATE',
      riff: 'ICRD',
      matroska: 'DATE_RECORDED',
      sentinelMustHave: true,
      tagIoKeys: ['YEAR'],
      note: 'No year-only field exists in any format: Date is a full date '
          'everywhere. Sentinel YEAR is derived (first four characters). '
          'Storing a full date in TDRC vs a year-only value is a Glenn '
          'decision, not settled here.',
    ),
    FrameMapping(
      unified: 'Track Number',
      id3v23: 'TRCK',
      id3v24: 'TRCK',
      mp4: 'trkn',
      asf: 'WM/TrackNumber',
      vorbis: 'TRACKNUMBER',
      riff: 'IPRT',
      matroska: 'PART_NUMBER',
      sentinelMustHave: true,
      tagIoKeys: ['TRACK', 'TRACK_TOTAL'],
      note: 'TRCK carries "n/total"; RIFF also accepts ITRK.',
    ),
    FrameMapping(
      unified: 'Genre',
      id3v23: 'TCON',
      id3v24: 'TCON',
      mp4: '©gen',
      asf: 'WM/Genre',
      vorbis: 'GENRE',
      riff: 'IGNR',
      matroska: 'GENRE',
      sentinelMustHave: true,
      tagIoKeys: ['GENRE'],
    ),
    FrameMapping(
      unified: 'Album Artist',
      id3v23: 'TPE2',
      id3v24: 'TPE2',
      mp4: 'aART',
      asf: 'WM/AlbumArtist',
      vorbis: 'ALBUMARTIST',
      matroska: 'ARTIST/50',
      sentinelMustHave: true,
      tagIoKeys: ['ALBUM_ARTIST'],
      note: 'No RIFF mapping.',
    ),
    FrameMapping(
      unified: 'Arranger',
      id3v23: 'IPLS',
      id3v24: 'TIPL',
      mp4: 'ARRANGER',
      asf: 'WM/Producer',
      vorbis: 'ARRANGER',
      riff: 'IENG',
      matroska: 'ARRANGER',
      lossyOnRoundTrip: true,
      note: 'ID3v2.3 uses one IPLS frame for both Arranger and Performer; '
          'read-back shows both as Arranger. Values use the '
          '"involvement|involvee|..." string-list format.',
    ),
    FrameMapping(
      unified: 'Author',
      id3v23: 'TOLY',
      id3v24: 'TOLY',
      mp4: 'AUTHOR',
      vorbis: 'AUTHOR',
      matroska: 'WRITTEN_BY',
    ),
    FrameMapping(
      unified: 'BPM',
      id3v23: 'TBPM',
      id3v24: 'TBPM',
      mp4: 'tmpo',
      asf: 'WM/BeatsPerMinute',
      vorbis: 'BPM',
      riff: 'IBPM',
      matroska: 'BPM',
    ),
    FrameMapping(
      unified: 'Catalog Number',
      id3v23: 'TXXX:CATALOGNUMBER',
      id3v24: 'TXXX:CATALOGNUMBER',
      vorbis: 'CATALOGNUMBER',
      matroska: 'CATALOG_NUMBER',
      note: 'TXXX user-defined text frame with description CATALOGNUMBER; '
          'no MP4/ASF home.',
    ),
    FrameMapping(
      unified: 'Compilation',
      id3v23: 'TCMP',
      id3v24: 'TCMP',
      mp4: 'cpil',
      vorbis: 'COMPILATION',
      matroska: 'COMPILATION',
    ),
    FrameMapping(
      unified: 'Composer',
      id3v23: 'TCOM',
      id3v24: 'TCOM',
      mp4: '©wrt',
      asf: 'WM/Composer',
      vorbis: 'COMPOSER',
      riff: 'IMUS',
      matroska: 'COMPOSER',
      tagIoKeys: ['COMPOSER'],
    ),
    FrameMapping(
      unified: 'Conductor',
      id3v23: 'TPE3',
      id3v24: 'TPE3',
      mp4: 'CONDUCTOR',
      asf: 'WM/Conductor',
      vorbis: 'CONDUCTOR',
      matroska: 'CONDUCTOR',
    ),
    FrameMapping(
      unified: 'Copyright',
      id3v23: 'TCOP',
      id3v24: 'TCOP',
      mp4: 'cprt',
      asf: 'Copyright',
      vorbis: 'COPYRIGHT',
      riff: 'ICOP',
      matroska: 'COPYRIGHT',
    ),
    FrameMapping(
      unified: 'Description',
      id3v23: 'TIT3',
      id3v24: 'TIT3',
      mp4: 'desc',
      asf: 'WM/SubTitleDescription',
      vorbis: 'DESCRIPTION',
      matroska: 'DESCRIPTION',
    ),
    FrameMapping(
      unified: 'Disc Number',
      id3v23: 'TPOS',
      id3v24: 'TPOS',
      mp4: 'disk',
      asf: 'WM/PartOfSet',
      vorbis: 'DISCNUMBER',
      matroska: 'PART_NUMBER/50',
      tagIoKeys: ['DISC_NO', 'DISC_TOTAL'],
      note: 'TPOS carries "n/total".',
    ),
    FrameMapping(
      unified: 'Encoded-by',
      id3v23: 'TENC',
      id3v24: 'TENC',
      mp4: '©enc',
      asf: 'WM/EncodedBy',
      vorbis: 'ENCODED-BY',
      riff: 'ITCH',
      matroska: 'ENCODER',
      tagIoKeys: ['ENCODER'],
    ),
    FrameMapping(
      unified: 'Encoder Settings',
      id3v23: 'TSSE',
      id3v24: 'TSSE',
      mp4: '©too',
      asf: 'WM/EncodingSettings',
      vorbis: 'ENCODERSETTINGS',
      riff: 'ISFT',
      matroska: 'ENCODER_SETTINGS',
    ),
    FrameMapping(
      unified: 'Encoding Time',
      id3v24: 'TDEN',
      asf: 'WM/EncodingTime',
      vorbis: 'ENCODINGTIME',
      riff: 'IDIT',
      matroska: 'DATE_ENCODED',
      note: 'v2.4-only frame: no ID3v2.3 home, so a v2.4-to-v2.3 '
          'conversion drops it.',
    ),
    FrameMapping(
      unified: 'Grouping',
      id3v23: 'GRP1',
      id3v24: 'GRP1',
      mp4: '©grp',
      vorbis: 'GROUPING',
      matroska: 'GROUPING',
    ),
    FrameMapping(
      unified: 'Initial Key',
      id3v23: 'TKEY',
      id3v24: 'TKEY',
      asf: 'WM/InitialKey',
      vorbis: 'INITIALKEY',
      matroska: 'INITIAL_KEY',
    ),
    FrameMapping(
      unified: 'ISRC',
      id3v23: 'TSRC',
      id3v24: 'TSRC',
      mp4: 'ISRC',
      asf: 'WM/ISRC',
      vorbis: 'ISRC',
      riff: 'ISRC',
      matroska: 'ISRC',
    ),
    FrameMapping(
      unified: 'Language',
      id3v23: 'TLAN',
      id3v24: 'TLAN',
      mp4: 'LANGUAGE',
      asf: 'WM/Language',
      vorbis: 'LANGUAGE',
      riff: 'ILNG',
      matroska: 'LANGUAGE',
      tagIoKeys: ['LANGUAGE'],
    ),
    FrameMapping(
      unified: 'Lyricist',
      id3v23: 'TEXT',
      id3v24: 'TEXT',
      mp4: 'LYRICIST',
      asf: 'WM/Writer',
      vorbis: 'LYRICIST',
      riff: 'IWRI',
      matroska: 'LYRICIST',
    ),
    FrameMapping(
      unified: 'Lyrics',
      id3v23: 'USLT',
      id3v24: 'USLT',
      mp4: '©lyr',
      asf: 'WM/Lyrics',
      vorbis: 'LYRICS',
      matroska: 'LYRICS',
      sentinelMustHave: true,
      tagIoKeys: ['LYRICS'],
      note: 'No RIFF mapping.',
    ),
    FrameMapping(
      unified: 'Media',
      id3v23: 'TMED',
      id3v24: 'TMED',
      mp4: 'SOURCEMEDIA',
      vorbis: 'SOURCEMEDIA',
      riff: 'IMED',
      matroska: 'ORIGINAL_MEDIA_TYPE',
    ),
    FrameMapping(
      unified: 'Mood',
      id3v24: 'TMOO',
      asf: 'WM/Mood',
      vorbis: 'MOOD',
      matroska: 'MOOD',
      note: 'v2.4-only frame: no ID3v2.3 home, so a v2.4-to-v2.3 '
          'conversion drops it.',
    ),
    FrameMapping(
      unified: 'Original Album',
      id3v23: 'TOAL',
      id3v24: 'TOAL',
      mp4: 'ORIGINALALBUM',
      asf: 'WM/OriginalAlbumTitle',
      vorbis: 'ORIGINALALBUM',
      matroska: 'ORIGINALALBUM',
    ),
    FrameMapping(
      unified: 'Original Artist',
      id3v23: 'TOPE',
      id3v24: 'TOPE',
      mp4: 'ORIGINALARTIST',
      asf: 'WM/OriginalArtist',
      vorbis: 'ORIGINALARTIST',
      matroska: 'ORIGINALARTIST',
    ),
    FrameMapping(
      unified: 'Original Date',
      id3v23: 'TORY',
      id3v24: 'TDOR',
      mp4: 'ORIGINALDATE',
      asf: 'WM/OriginalReleaseYear',
      vorbis: 'ORIGINALDATE',
      matroska: 'ORIGINALDATE',
    ),
    FrameMapping(
      unified: 'Performer',
      id3v23: 'IPLS',
      id3v24: 'TMCL',
      mp4: 'PERFORMER',
      vorbis: 'PERFORMER',
      riff: 'ISTR',
      matroska: 'PERFORMER',
      lossyOnRoundTrip: true,
      note: 'ID3v2.3 uses one IPLS frame for both Arranger and Performer; '
          'read-back shows both as Arranger. Values use the '
          '"involvement|involvee|..." string-list format.',
    ),
    FrameMapping(
      unified: 'Picture',
      id3v23: 'APIC',
      id3v24: 'APIC',
      mp4: 'covr',
      asf: 'WM/Picture',
      vorbis: 'METADATA_BLOCK_PICTURE',
      matroska: 'Attachment',
      sentinelMustHave: true,
      tagIoKeys: ['ARTWORK_BASE64'],
      note: 'No RIFF mapping (no standard picture chunk in Kid3\'s table). '
          'Vorbis also accepts COVERART on read; Tagger writes '
          'METADATA_BLOCK_PICTURE.',
    ),
    FrameMapping(
      unified: 'Publisher',
      id3v23: 'TPUB',
      id3v24: 'TPUB',
      mp4: 'PUBLISHER',
      asf: 'WM/Publisher',
      vorbis: 'PUBLISHER',
      riff: 'IPUB',
      matroska: 'LABEL_CODE',
    ),
    FrameMapping(
      unified: 'Rating',
      id3v23: 'POPM',
      id3v24: 'POPM',
      mp4: 'rate',
      asf: 'WM/SharedUserRating',
      vorbis: 'RATING',
      riff: 'IRTD',
      matroska: 'RATING',
    ),
    FrameMapping(
      unified: 'Release Country',
      id3v23: 'TXXX:RELEASECOUNTRY',
      id3v24: 'TXXX:RELEASECOUNTRY',
      vorbis: 'RELEASECOUNTRY',
      riff: 'ICNT',
      matroska: 'RELEASECOUNTRY',
      note: 'TXXX user-defined text frame with description RELEASECOUNTRY; '
          'no MP4/ASF home.',
    ),
    FrameMapping(
      unified: 'Release Date',
      id3v24: 'TDRL',
      mp4: 'RELEASEDATE',
      vorbis: 'RELEASEDATE',
      matroska: 'DATE_RELEASED/50',
      note: 'v2.4-only frame: no ID3v2.3 home, so a v2.4-to-v2.3 '
          'conversion drops it.',
    ),
    FrameMapping(
      unified: 'Remixer',
      id3v23: 'TPE4',
      id3v24: 'TPE4',
      mp4: 'REMIXER',
      asf: 'WM/ModifiedBy',
      vorbis: 'REMIXER',
      riff: 'IEDT',
      matroska: 'REMIXED_BY',
    ),
    FrameMapping(
      unified: 'Sort Album',
      id3v23: 'TSOA',
      id3v24: 'TSOA',
      mp4: 'soal',
      asf: 'WM/AlbumSortOrder',
      vorbis: 'ALBUMSORT',
      matroska: 'TITLESORT/50',
    ),
    FrameMapping(
      unified: 'Sort Album Artist',
      id3v23: 'TSO2',
      id3v24: 'TSO2',
      mp4: 'soaa',
      vorbis: 'ALBUMARTISTSORT',
      matroska: 'ARTISTSORT/50',
    ),
    FrameMapping(
      unified: 'Sort Artist',
      id3v23: 'TSOP',
      id3v24: 'TSOP',
      mp4: 'soar',
      asf: 'WM/ArtistSortOrder',
      vorbis: 'ARTISTSORT',
      matroska: 'ARTISTSORT',
    ),
    FrameMapping(
      unified: 'Sort Composer',
      id3v23: 'TSOC',
      id3v24: 'TSOC',
      mp4: 'soco',
      vorbis: 'COMPOSERSORT',
      matroska: 'COMPOSERSORT',
    ),
    FrameMapping(
      unified: 'Sort Name',
      id3v23: 'TSOT',
      id3v24: 'TSOT',
      mp4: 'sonm',
      asf: 'WM/TitleSortOrder',
      vorbis: 'TITLESORT',
      matroska: 'TITLESORT',
    ),
    FrameMapping(
      unified: 'Subtitle',
      id3v24: 'TSST',
      mp4: 'SUBTITLE',
      asf: 'WM/SubTitle',
      vorbis: 'SUBTITLE',
      riff: 'PRT1',
      matroska: 'SUBTITLE',
      note: 'v2.4-only frame: no ID3v2.3 home, so a v2.4-to-v2.3 '
          'conversion drops it.',
    ),
    FrameMapping(
      unified: 'Website',
      id3v23: 'WOAR',
      id3v24: 'WOAR',
      mp4: 'WEBSITE',
      asf: 'WM/AuthorURL',
      vorbis: 'WEBSITE',
      riff: 'IBSU',
      matroska: 'WEBSITE',
    ),
    FrameMapping(
      unified: 'Work',
      id3v23: 'TIT1',
      id3v24: 'TIT1',
      mp4: '©wrk',
      asf: 'WM/ContentGroupDescription',
      vorbis: 'WORK',
      matroska: 'WORK',
      note: 'Kid3 maps TIT1 to Work; Picard maps GRP1 to grouping and '
          'leaves TIT1 unassigned. Tagger follows Kid3 here.',
    ),
    FrameMapping(
      unified: 'WWW Audio File',
      id3v23: 'WOAF',
      id3v24: 'WOAF',
      asf: 'WM/AudioFileURL',
      vorbis: 'WWWAUDIOFILE',
      matroska: 'WWWAUDIOFILE',
    ),
    FrameMapping(
      unified: 'WWW Audio Source',
      id3v23: 'WOAS',
      id3v24: 'WOAS',
      asf: 'WM/AudioSourceURL',
      vorbis: 'WWWAUDIOSOURCE',
      matroska: 'WWWAUDIOSOURCE',
    ),
  ];

  static FrameMapping? byUnifiedName(String unified) {
    for (final row in rows) {
      if (row.unified == unified) return row;
    }
    return null;
  }

  static FrameMapping? byTagIoKey(String tagIoKey) {
    for (final row in rows) {
      if (row.tagIoKeys.contains(tagIoKey)) return row;
    }
    return null;
  }

  /// The frame id for a unified field in a format, or null when the format
  /// has no mapping for it.
  static String? frameId(String unified, FrameFormat format) =>
      byUnifiedName(unified)?.frameIdFor(format);

  /// True when writing this field in this format and reading it back can
  /// lose or misattribute the value (IPLS collision, v2.4-only frames
  /// written to a v2.3 tag).
  static bool isLossy(String unified, FrameFormat format) {
    final row = byUnifiedName(unified);
    if (row == null) return false;
    if (row.lossyOnRoundTrip) return true;
    if (format == FrameFormat.id3v23) return row.id3v23 == null;
    return false;
  }
}
