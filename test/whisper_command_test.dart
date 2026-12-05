// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/speech_to_text.dart';

void main() {
  group('Whisper command builders', () {
    test('command prepends voice cleanup before the whisper filter', () {
      final cmd = buildWhisperCommand(
        inputPath: '/tmp/voice.wav',
        modelPath: '/models/ggml-base.en.bin',
        language: 'en',
        srtPath: '/tmp/voice.srt',
      );
      expect(cmd, contains('highpass=f=80,dynaudnorm,whisper='));
      expect(
        cmd.indexOf('highpass=f=80,dynaudnorm,'),
        lessThan(cmd.indexOf('whisper=')),
      );
    });

    test('command matches the voice-path shape for plain paths', () {
      expect(
        buildWhisperCommand(
          inputPath: '/tmp/voice.wav',
          modelPath: '/models/ggml-base.en.bin',
          language: 'en',
          srtPath: '/tmp/voice.srt',
        ),
        equals(
          '-y -i "/tmp/voice.wav" -vn -af "highpass=f=80,dynaudnorm,whisper=model=\'/models/ggml-base.en.bin\':language=en:destination=\'/tmp/voice.srt\':format=srt" -f null -',
        ),
      );
    });

    test('model and destination paths with filter separators stay quoted', () {
      final cmd = buildWhisperCommand(
        inputPath: '/tmp/voice.wav',
        modelPath: '/models/with:colon,comma/ggml-base.en.bin',
        language: 'en',
        srtPath: '/tmp/with:colon/out.srt',
      );
      expect(cmd, contains("model='/models/with:colon,comma/ggml-base.en.bin'"));
      expect(cmd, contains("destination='/tmp/with:colon/out.srt'"));
    });

    test('single quotes and backslashes in paths are escaped', () {
      expect(
        escapeFilterValue("/models/it's/ggml-base.en.bin"),
        equals(r"'/models/it\'s/ggml-base.en.bin'"),
      );
      expect(
        escapeFilterValue(r'/models/with\backslash/ggml-base.en.bin'),
        equals(r"'/models/with\\backslash/ggml-base.en.bin'"),
      );
    });

    test('filter chain carries cleanup, model, language, destination and format', () {
      expect(
        buildWhisperFilterChain(
          modelPath: '/models/ggml-base.en.bin',
          language: 'es',
          srtPath: '/tmp/voice.srt',
        ),
        equals(
          "highpass=f=80,dynaudnorm,whisper=model='/models/ggml-base.en.bin':language=es:destination='/tmp/voice.srt':format=srt",
        ),
      );
    });
  });
}
