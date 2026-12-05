// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';

Future<Map<String, int>> probeStreams(String path) async {
  try {
    final session = await FFprobeKit.getMediaInformationAsync(path);
    final info = session.getMediaInformation();
    if (info == null) return {};
    int video = 0, audio = 0;
    for (final s in info.streams) {
      if (s.type == 'video') video++;
      if (s.type == 'audio') audio++;
    }
    return {'video': video, 'audio': audio};
  } catch (_) {
    return {};
  }
}

Future<int?> probeDurationMs(String path) async {
  try {
    final session = await FFprobeKit.getMediaInformationAsync(path);
    final info = session.getMediaInformation();
    final seconds = double.tryParse(info?.duration ?? "");
    if (seconds == null || seconds <= 0) return null;
    return (seconds * 1000).round();
  } catch (_) {
    return null;
  }
}

Future<String?> probeAudioCodec(String path) async {
  try {
    final session = await FFprobeKit.getMediaInformationAsync(path);
    final info = session.getMediaInformation();
    if (info == null) return null;
    for (final s in info.streams) {
      if (s.type == 'audio') return s.codec?.toLowerCase();
    }
    return null;
  } catch (_) {
    return null;
  }
}

class AudioFormat {
  const AudioFormat({required this.sampleRateHz, required this.channels});
  final int? sampleRateHz;
  final int? channels;
  bool get isKnown => sampleRateHz != null && channels != null;
}

bool audioFormatsMatch(AudioFormat a, AudioFormat b) {
  if (!a.isKnown || !b.isKnown) return false;
  return a.sampleRateHz == b.sampleRateHz && a.channels == b.channels;
}

Future<AudioFormat?> probeAudioFormat(String path) async {
  try {
    final session = await FFprobeKit.getMediaInformationAsync(path);
    final info = session.getMediaInformation();
    if (info == null) return null;
    for (final s in info.streams) {
      if (s.type == 'audio') {
        final props = s.allProperties ?? s.toJson();
        return AudioFormat(
          sampleRateHz: int.tryParse(s.sampleRate ?? props['sample_rate']?.toString() ?? ''),
          channels: int.tryParse(props['channels']?.toString() ?? ''),
        );
      }
    }
    return null;
  } catch (_) {
    return null;
  }
}
