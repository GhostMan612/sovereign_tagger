// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/tag_model.dart';

Uint8List pngBytes(int width, int height) {
  final out = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52,
  ];
  for (final value in [width, height]) {
    out.addAll([
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ]);
  }
  out.addAll([0x08, 0x02, 0x00, 0x00, 0x00]);
  return Uint8List.fromList(out);
}

Uint8List jpegBytes(int width, int height) {
  final out = <int>[
    0xFF, 0xD8,
    0xFF, 0xE0, 0x00, 0x10,
    0x4A, 0x46, 0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01, 0x00, 0x01,
    0x00, 0x00,
    0xFF, 0xC0, 0x00, 0x11, 0x08,
    (height >> 8) & 0xFF, height & 0xFF,
    (width >> 8) & 0xFF, width & 0xFF,
    0x03, 0x01, 0x22, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01,
  ];
  return Uint8List.fromList(out);
}

void main() {
  group('packed disc/track', () {
    test('disc*1000+track packs and unpacks', () {
      final model = TagModel.fromTagMap(
        const {'TRACK': '7', 'DISC_NO': '2'},
      );
      expect(model.packedTrack, 2007);
      expect(model.disc, 2);
      expect(model.track, 7);
    });

    test('missing disc packs as track only', () {
      final model = TagModel.fromTagMap(const {'TRACK': '42'});
      expect(model.packedTrack, 42);
      expect(model.disc, 0);
      expect(model.track, 42);
    });

    test('withPackedTrack writes DISC_NO and TRACK', () {
      final model = TagModel.fromTagMap(const {'TITLE': 'X'})
          .withPackedTrack(3005);
      expect(model.tags['DISC_NO'], '3');
      expect(model.tags['TRACK'], '5');
      expect(model.packedTrack, 3005);
    });

    test('withPackedTrack below 1000 drops DISC_NO', () {
      final model = TagModel.fromTagMap(
        const {'TITLE': 'X', 'DISC_NO': '2', 'TRACK': '9'},
      ).withPackedTrack(4);
      expect(model.tags.containsKey('DISC_NO'), isFalse);
      expect(model.tags['TRACK'], '4');
    });
  });

  group('normalized year', () {
    test('two-digit years disambiguate at the 20 boundary', () {
      expect(TagModel.normalizeYearValue(21), 1921);
      expect(TagModel.normalizeYearValue(99), 1999);
      expect(TagModel.normalizeYearValue(20), 2020);
      expect(TagModel.normalizeYearValue(1), 2001);
    });

    test('zero is the unknown sentinel, not year 0', () {
      expect(TagModel.normalizeYearValue(0), TagModel.unknownYearSentinel);
      expect(TagModel.unknownYearSentinel, 10000);
    });

    test('four-digit years pass through', () {
      expect(TagModel.normalizeYearValue(1998), 1998);
      expect(TagModel.normalizeYearValue(2026), 2026);
    });

    test('yearValue reads the YEAR tag through the rule', () {
      expect(
        TagModel.fromTagMap(const {'YEAR': '98'}).yearValue,
        1998,
      );
      expect(
        TagModel.fromTagMap(const {'YEAR': '05'}).yearValue,
        2005,
      );
      expect(
        TagModel.fromTagMap(const {'YEAR': ''}).yearValue,
        isNull,
      );
      expect(
        TagModel.fromTagMap(const {'YEAR': 'unknown'}).yearValue,
        isNull,
      );
    });
  });

  group('presence bitmask', () {
    test('empty map is not scanned', () {
      expect(TagModel.fromTagMap(const {}).presence, TagModel.notScanned);
    });

    test('a tag key sets HAS_TAG only', () {
      final presence = TagModel.fromTagMap(const {'TITLE': 'X'}).presence;
      expect(presence & TagModel.hasTag, TagModel.hasTag);
      expect(presence & TagModel.hasProperties, 0);
      expect(presence & TagModel.hasArtwork, 0);
      expect(presence & TagModel.hasLyrics, 0);
    });

    test('DURATION_MS sets HAS_PROPERTIES', () {
      final presence =
          TagModel.fromTagMap(const {'DURATION_MS': '1234'}).presence;
      expect(presence & TagModel.hasProperties, TagModel.hasProperties);
    });

    test('artwork sets HAS_ARTWORK and decodes bounds only', () {
      final model = TagModel.fromTagMap({
        'ARTWORK_BASE64': base64Encode(pngBytes(300, 200)),
      });
      expect(model.presence & TagModel.hasArtwork, TagModel.hasArtwork);
      expect(model.hasArtworkBytes, isTrue);
      expect(model.artworkWidth, 300);
      expect(model.artworkHeight, 200);
    });

    test('synced lyrics set HAS_LYRICS with parsed lines', () {
      const lrc = '[00:01.00]First line\n[00:04.50]Second line';
      final model = TagModel.fromTagMap({'LYRICS': lrc});
      expect(model.presence & TagModel.hasLyrics, TagModel.hasLyrics);
      expect(model.syncedLyrics.length, 2);
      expect(model.syncedLyrics.first.text, 'First line');
      expect(
        model.syncedLyrics.first.stamp,
        const Duration(seconds: 1),
      );
    });

    test('plain lyrics set HAS_LYRICS with no synced lines', () {
      final model = TagModel.fromTagMap({'LYRICS': 'Just words\nNo stamps'});
      expect(model.presence & TagModel.hasLyrics, TagModel.hasLyrics);
      expect(model.syncedLyrics, isEmpty);
    });
  });

  group('artwork bounds-only decode', () {
    test('PNG dimensions come from the IHDR', () {
      expect(TagModel.decodeImageBounds(pngBytes(640, 480)), (640, 480));
    });

    test('JPEG dimensions come from the SOF0 frame', () {
      expect(TagModel.decodeImageBounds(jpegBytes(800, 600)), (800, 600));
    });

    test('unknown bytes decode to zero bounds', () {
      expect(
        TagModel.decodeImageBounds(Uint8List.fromList([1, 2, 3, 4])),
        (0, 0),
      );
    });
  });

  group('toTagMap round-trip', () {
    test('tags survive fromTagMap to toTagMap', () {
      const source = {
        'TITLE': 'Probe',
        'ARTIST': 'AC/DC; Queen',
        'TRACK': '7',
        'DISC_NO': '2',
        'YEAR': '98',
      };
      final back = TagModel.fromTagMap(source).toTagMap();
      for (final entry in source.entries) {
        expect(back[entry.key], entry.value);
      }
    });

    test('ReplayGain fields travel in extras and round-trip', () {
      const source = {'REPLAYGAIN_TRACK_GAIN': '-1.00 dB'};
      final model = TagModel.fromTagMap(source);
      expect(model.extras['REPLAYGAIN_TRACK_GAIN'], '-1.00 dB');
      expect(
        model.toTagMap()['REPLAYGAIN_TRACK_GAIN'],
        '-1.00 dB',
      );
    });

    test('artwork bytes round-trip as base64', () {
      final bytes = pngBytes(16, 16);
      final model = TagModel.fromTagMap({
        'ARTWORK_BASE64': base64Encode(bytes),
      });
      expect(
        base64Decode(model.toTagMap()['ARTWORK_BASE64']!),
        bytes,
      );
    });
  });

  group('split views', () {
    test('artists never split AC/DC on its slash', () {
      final model = TagModel.fromTagMap(
        const {'ARTIST': 'AC/DC; Queen'},
      );
      expect(model.artists, ['AC/DC', 'Queen']);
    });

    test('artists never split a duo on &', () {
      final model = TagModel.fromTagMap(
        const {'ARTIST': 'Simon & Garfunkel'},
      );
      expect(model.artists, ['Simon & Garfunkel']);
    });

    test('genres split on comma and semicolon', () {
      final model = TagModel.fromTagMap(
        const {'GENRE': 'Rock, Pop; Jazz'},
      );
      expect(model.genres, ['Rock', 'Pop', 'Jazz']);
    });
  });

  group('waveform and synced text', () {
    test('syncedLyricsText re-stamps parsed lines', () {
      const lrc = '[00:01.00]First line\n[00:04.50]Second line';
      final model = TagModel.fromTagMap({'LYRICS': lrc});
      expect(
        model.syncedLyricsText,
        '[00:01.00]First line\n[00:04.50]Second line',
      );
    });

    test('waveform and extras survive the constructor', () {
      final model = TagModel(
        waveform: const [0.1, 0.5, 0.9],
        extras: const {'CUSTOM': 'v'},
      );
      expect(model.waveform, [0.1, 0.5, 0.9]);
      expect(model.extras['CUSTOM'], 'v');
    });
  });
}
