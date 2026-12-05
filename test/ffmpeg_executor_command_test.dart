// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/ffmpeg_executor.dart';

void main() {
  group('FFmpegExecutor.normalizeCommand (audit3 FF3)', () {
    test('issued command gains -nostdin -hide_banner first, original preserved verbatim', () {
      const raw = '-y -i "/in.mp4" -vn -c:a aac -b:a 192k "/out.m4a"';
      final issued = FFmpegExecutor.normalizeCommand(raw);
      expect(issued, startsWith('-nostdin -hide_banner '));
      expect(issued, equals('-nostdin -hide_banner $raw'));
    });

    test('help-style command gains -nostdin ahead of its own -hide_banner', () {
      final issued = FFmpegExecutor.normalizeCommand('-hide_banner -h filter=whisper');
      expect(issued, startsWith('-nostdin -hide_banner -hide_banner -h filter=whisper'));
    });

    test('already-prefixed command is not doubled', () {
      const raw = '-nostdin -hide_banner -y -i "/in.mp4" "/out.mp4"';
      expect(FFmpegExecutor.normalizeCommand(raw), equals(raw));
    });
  });
}
