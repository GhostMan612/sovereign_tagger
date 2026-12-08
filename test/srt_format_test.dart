// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/srt_format.dart';

const String _sampleSrt = '''
1
00:00:01,234 --> 00:00:04,567
Hello world

2
00:00:05,000 --> 00:00:07,500
Second line
still the same cue

3
00:01:10,000 --> 00:01:12,000
<|startoftranscript|>Tagged <|en|> line [MUSIC]

''';

void main() {
  group('parseSrtCues', () {
    test('parses ids, timings and multi-line cue text', () {
      final cues = parseSrtCues(_sampleSrt);
      expect(cues.length, 3);
      expect(cues[0].start, const Duration(seconds: 1, milliseconds: 234));
      expect(cues[0].end, const Duration(seconds: 4, milliseconds: 567));
      expect(cues[0].text, 'Hello world');
      expect(cues[1].text, 'Second line still the same cue');
      expect(cues[2].start, const Duration(minutes: 1, seconds: 10));
    });

    test('strips whisper control tags and bracketed noise tokens', () {
      final cues = parseSrtCues(_sampleSrt);
      expect(cues[2].text, 'Tagged line');
    });

    test('keeps bare-number lyric lines and tolerates CRLF', () {
      const srt = '1\r\n00:00:01,000 --> 00:00:02,000\r\n1979\r\n\r\n';
      final cues = parseSrtCues(srt);
      expect(cues.length, 1);
      expect(cues[0].text, '1979');
    });

    test('skips cues with unparseable timings and empty text', () {
      const srt = '''
1
not a timing line
Ghost line

2
00:00:03,000 --> 00:00:04,000

3
00:00:05,000 --> 00:00:06,000
Kept
''';
      final cues = parseSrtCues(srt);
      expect(cues.length, 1);
      expect(cues[0].text, 'Kept');
    });

    test('empty input yields no cues', () {
      expect(parseSrtCues(''), isEmpty);
      expect(parseSrtCues('\n\n'), isEmpty);
    });
  });

  group('srtToVtt', () {
    test('emits a WEBVTT header with dot decimals and blank-line cues', () {
      expect(
        srtToVtt(_sampleSrt),
        'WEBVTT\n\n'
        '00:00:01.234 --> 00:00:04.567\n'
        'Hello world\n'
        '\n'
        '00:00:05.000 --> 00:00:07.500\n'
        'Second line still the same cue\n'
        '\n'
        '00:01:10.000 --> 00:01:12.000\n'
        'Tagged line\n',
      );
    });

    test('empty input yields only the header', () {
      expect(srtToVtt(''), 'WEBVTT\n');
    });
  });

  group('srtToLrc', () {
    test('emits one [mm:ss.xx] line per cue from the cue start', () {
      expect(
        srtToLrc(_sampleSrt),
        '[00:01.23]Hello world\n'
        '[00:05.00]Second line still the same cue\n'
        '[01:10.00]Tagged line',
      );
    });

    test('empty input yields an empty string', () {
      expect(srtToLrc(''), '');
    });
  });
}
