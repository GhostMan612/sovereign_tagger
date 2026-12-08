// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:typed_data';

import 'lrc.dart';
import 'tag_io.dart';
import 'tag_split_prefs.dart';

class TagModel {
  static const int hasTag = 1;
  static const int hasProperties = 2;
  static const int hasArtwork = 4;
  static const int hasLyrics = 8;
  static const int notScanned = 0;

  static const int unknownYearSentinel = 10000;

  static const List<String> replayGainKeys = [
    'REPLAYGAIN_TRACK_GAIN',
    'REPLAYGAIN_TRACK_PEAK',
    'REPLAYGAIN_ALBUM_GAIN',
    'REPLAYGAIN_ALBUM_PEAK',
  ];

  final Map<String, String> tags;
  final int presence;
  final int durationMs;
  final int bitrate;
  final int sampleRate;
  final int bitsPerSample;
  final int channels;
  final String codec;
  final bool hasVideo;
  final Uint8List? artworkBytes;
  final String? artworkPath;
  final int artworkWidth;
  final int artworkHeight;
  final String lyrics;
  final List<LrcLine> syncedLyrics;
  final List<double> waveform;
  final Map<String, String> extras;

  TagModel({
    Map<String, String>? tags,
    this.presence = notScanned,
    this.durationMs = 0,
    this.bitrate = 0,
    this.sampleRate = 0,
    this.bitsPerSample = 0,
    this.channels = 0,
    this.codec = '',
    this.hasVideo = false,
    this.artworkBytes,
    this.artworkPath,
    this.artworkWidth = 0,
    this.artworkHeight = 0,
    this.lyrics = '',
    List<LrcLine>? syncedLyrics,
    List<double>? waveform,
    Map<String, String>? extras,
  })  : tags = Map<String, String>.unmodifiable(tags ?? const {}),
        syncedLyrics = List<LrcLine>.unmodifiable(syncedLyrics ?? const []),
        waveform = List<double>.unmodifiable(waveform ?? const []),
        extras = Map<String, String>.unmodifiable(extras ?? const {});

  factory TagModel.fromTagMap(Map<String, String> map) {
    var presence = notScanned;
    if (map.keys.any(TagIO.editableKeys.contains)) presence |= hasTag;
    if (map.containsKey('DURATION_MS')) presence |= hasProperties;
    final artworkBase64 = map['ARTWORK_BASE64'] ?? '';
    Uint8List? artworkBytes;
    var artworkWidth = 0;
    var artworkHeight = 0;
    if (artworkBase64.isNotEmpty) {
      presence |= hasArtwork;
      try {
        artworkBytes = base64Decode(artworkBase64);
        final bounds = decodeImageBounds(artworkBytes);
        artworkWidth = bounds.$1;
        artworkHeight = bounds.$2;
      } catch (_) {
        artworkBytes = null;
      }
    }
    final lyrics = map['LYRICS'] ?? '';
    List<LrcLine> syncedLyrics = const [];
    if (lyrics.trim().isNotEmpty) {
      presence |= hasLyrics;
      if (Lrc.isSynced(lyrics)) syncedLyrics = Lrc.parse(lyrics);
    }
    final extras = <String, String>{};
    for (final key in replayGainKeys) {
      final value = map[key];
      if (value != null) extras[key] = value;
    }
    for (final entry in map.entries) {
      if (TagIO.editableKeys.contains(entry.key)) continue;
      if (entry.key == 'DURATION_MS') continue;
      if (replayGainKeys.contains(entry.key)) continue;
      extras[entry.key] = entry.value;
    }
    return TagModel(
      tags: {for (final k in TagIO.editableKeys) if (map.containsKey(k)) k: map[k]!},
      presence: presence,
      durationMs: int.tryParse(map['DURATION_MS'] ?? '') ?? 0,
      artworkBytes: artworkBytes,
      artworkWidth: artworkWidth,
      artworkHeight: artworkHeight,
      lyrics: lyrics,
      syncedLyrics: syncedLyrics,
      extras: extras,
    );
  }

  Map<String, String> toTagMap() {
    final out = Map<String, String>.of(tags);
    if (artworkBytes != null && artworkBytes!.isNotEmpty) {
      out['ARTWORK_BASE64'] = base64Encode(artworkBytes!);
    }
    if (lyrics.isNotEmpty) out['LYRICS'] = lyrics;
    out.addAll(extras);
    return out;
  }

  int get packedTrack {
    final disc = int.tryParse((tags['DISC_NO'] ?? '').split('/').first.trim()) ?? 0;
    final track = int.tryParse((tags['TRACK'] ?? '').split('/').first.trim()) ?? 0;
    return disc * 1000 + track;
  }

  int get disc => packedTrack ~/ 1000;

  int get track => packedTrack % 1000;

  TagModel withPackedTrack(int packed) {
    final next = Map<String, String>.of(tags);
    final nextDisc = packed ~/ 1000;
    final nextTrack = packed % 1000;
    if (nextDisc > 0) {
      next['DISC_NO'] = nextDisc.toString();
    } else {
      next.remove('DISC_NO');
    }
    if (nextTrack > 0) {
      next['TRACK'] = nextTrack.toString();
    } else {
      next.remove('TRACK');
    }
    return copyWith(tags: next);
  }

  TagModel copyWith({
    Map<String, String>? tags,
    int? presence,
    int? durationMs,
    int? bitrate,
    int? sampleRate,
    int? bitsPerSample,
    int? channels,
    String? codec,
    bool? hasVideo,
    Uint8List? artworkBytes,
    String? artworkPath,
    int? artworkWidth,
    int? artworkHeight,
    String? lyrics,
    List<LrcLine>? syncedLyrics,
    List<double>? waveform,
    Map<String, String>? extras,
  }) {
    return TagModel(
      tags: tags ?? this.tags,
      presence: presence ?? this.presence,
      durationMs: durationMs ?? this.durationMs,
      bitrate: bitrate ?? this.bitrate,
      sampleRate: sampleRate ?? this.sampleRate,
      bitsPerSample: bitsPerSample ?? this.bitsPerSample,
      channels: channels ?? this.channels,
      codec: codec ?? this.codec,
      hasVideo: hasVideo ?? this.hasVideo,
      artworkBytes: artworkBytes ?? this.artworkBytes,
      artworkPath: artworkPath ?? this.artworkPath,
      artworkWidth: artworkWidth ?? this.artworkWidth,
      artworkHeight: artworkHeight ?? this.artworkHeight,
      lyrics: lyrics ?? this.lyrics,
      syncedLyrics: syncedLyrics ?? this.syncedLyrics,
      waveform: waveform ?? this.waveform,
      extras: extras ?? this.extras,
    );
  }

  static int normalizeYearValue(int year) {
    if (year < 0 || year > 99) return year;
    if (year == 0) return unknownYearSentinel;
    if (year > 20) return year + 1900;
    return year + 2000;
  }

  static int? normalizeYearString(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final digits = int.tryParse(trimmed.split(RegExp(r'[^0-9]')).first);
    if (digits == null) return null;
    return normalizeYearValue(digits);
  }

  int? get yearValue => normalizeYearString(tags['YEAR'] ?? '');

  List<String> get artists => TagSplitter.splitArtists(tags['ARTIST'] ?? '');

  List<String> get composers =>
      TagSplitter.splitComposers(tags['COMPOSER'] ?? '');

  List<String> get genres => TagSplitter.splitGenres(tags['GENRE'] ?? '');

  bool get hasArtworkBytes => artworkBytes != null && artworkBytes!.isNotEmpty;

  bool get hasArtworkHandle => hasArtworkBytes || (artworkPath ?? '').isNotEmpty;

  String get syncedLyricsText {
    if (syncedLyrics.isEmpty) return lyrics;
    return syncedLyrics
        .map((line) => '${Lrc.formatStamp(line.stamp)}${line.text}')
        .join('\n');
  }

  static (int, int) decodeImageBounds(Uint8List bytes) {
    int u8(int i) => bytes[i];
    int u16(int i) => (u8(i) << 8) | u8(i + 1);
    int u32(int i) => (u16(i) << 16) | u16(i + 2);
    if (bytes.length > 24 &&
        u8(0) == 0x89 &&
        u8(1) == 0x50 &&
        u8(2) == 0x4E &&
        u8(3) == 0x47) {
      return (u32(16), u32(20));
    }
    if (bytes.length < 4 || u8(0) != 0xFF || u8(1) != 0xD8) return (0, 0);
    var i = 2;
    while (i + 9 < bytes.length) {
      if (u8(i) != 0xFF) {
        i++;
        continue;
      }
      final marker = u8(i + 1);
      if (marker == 0xFF) {
        i++;
        continue;
      }
      if (marker == 0xD8 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
        i += 2;
        continue;
      }
      final isFrame = marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) return (u16(i + 7), u16(i + 5));
      i += 2 + u16(i + 2);
    }
    return (0, 0);
  }
}
