// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/media_probe.dart';

void main() {
  group('audioFormatsMatch', () {
    test('same sample rate and channels match', () {
      expect(
        audioFormatsMatch(
          const AudioFormat(sampleRateHz: 44100, channels: 2),
          const AudioFormat(sampleRateHz: 44100, channels: 2),
        ),
        isTrue,
      );
    });

    test('44.1 kHz vs 48 kHz do not match', () {
      expect(
        audioFormatsMatch(
          const AudioFormat(sampleRateHz: 44100, channels: 2),
          const AudioFormat(sampleRateHz: 48000, channels: 2),
        ),
        isFalse,
      );
    });

    test('mono vs stereo do not match', () {
      expect(
        audioFormatsMatch(
          const AudioFormat(sampleRateHz: 44100, channels: 1),
          const AudioFormat(sampleRateHz: 44100, channels: 2),
        ),
        isFalse,
      );
    });

    test('unprobed format never matches', () {
      expect(
        audioFormatsMatch(
          const AudioFormat(sampleRateHz: 44100, channels: 2),
          const AudioFormat(sampleRateHz: null, channels: null),
        ),
        isFalse,
      );
      expect(
        audioFormatsMatch(
          const AudioFormat(sampleRateHz: null, channels: 2),
          const AudioFormat(sampleRateHz: 44100, channels: 2),
        ),
        isFalse,
      );
    });
  });
}
