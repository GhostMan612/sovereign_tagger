// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'lrc.dart';

class SrtCue {
  final Duration start;
  final Duration end;
  final String text;
  const SrtCue(this.start, this.end, this.text);
}

final RegExp _srtTiming = RegExp(
  r'^(\d+):(\d{2}):(\d{2})[,.](\d{3})\s*-->\s*(\d+):(\d{2}):(\d{2})[,.](\d{3})\s*$',
);

Duration? _parseSrtTimestamp(String hours, String minutes, String seconds, String millis) {
  final h = int.tryParse(hours);
  final m = int.tryParse(minutes);
  final s = int.tryParse(seconds);
  final ms = int.tryParse(millis);
  if (h == null || m == null || s == null || ms == null) return null;
  if (m > 59 || s > 59) return null;
  return Duration(hours: h, minutes: m, seconds: s, milliseconds: ms);
}

String _cleanCueText(String raw) {
  return raw
      .replaceAll(RegExp(r'<\|[^>]*\|>'), '')
      .replaceAll(RegExp(r'\[_?[A-Z0-9_ ]+\]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _formatVttTimestamp(Duration d) {
  final hours = d.inHours.toString().padLeft(2, '0');
  final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  final millis = d.inMilliseconds.remainder(1000).toString().padLeft(3, '0');
  return '$hours:$minutes:$seconds.$millis';
}

List<SrtCue> parseSrtCues(String srt) {
  final cues = <SrtCue>[];
  Duration? start;
  Duration? end;
  final textLines = <String>[];

  void flush() {
    if (start == null || end == null) return;
    final text = _cleanCueText(textLines.join(' '));
    if (text.isNotEmpty) cues.add(SrtCue(start!, end!, text));
    start = null;
    end = null;
    textLines.clear();
  }

  for (final rawLine in srt.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      flush();
      continue;
    }
    final timing = _srtTiming.firstMatch(line);
    if (timing != null) {
      flush();
      start = _parseSrtTimestamp(
        timing.group(1)!,
        timing.group(2)!,
        timing.group(3)!,
        timing.group(4)!,
      );
      end = _parseSrtTimestamp(
        timing.group(5)!,
        timing.group(6)!,
        timing.group(7)!,
        timing.group(8)!,
      );
      if (start == null || end == null) {
        start = null;
        end = null;
      }
      continue;
    }
    if (start == null) continue;
    textLines.add(line);
  }
  flush();
  return cues;
}

String srtToVtt(String srt) {
  final cues = parseSrtCues(srt);
  if (cues.isEmpty) return 'WEBVTT\n';
  final out = StringBuffer('WEBVTT\n\n');
  for (var i = 0; i < cues.length; i++) {
    if (i > 0) out.write('\n');
    final cue = cues[i];
    out.write('${_formatVttTimestamp(cue.start)} --> ${_formatVttTimestamp(cue.end)}\n');
    out.write(cue.text);
    out.write('\n');
  }
  return out.toString();
}

String srtToLrc(String srt) {
  final cues = parseSrtCues(srt);
  return cues.map((cue) => '${Lrc.formatStamp(cue.start)}${cue.text}').join('\n');
}
