// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';

class ProbeSummary {
  final String? videoCodec;
  final String? pixelFormat;
  final String? audioCodec;
  final int? sampleRateHz;
  final int? width;
  final int? height;

  const ProbeSummary({
    required this.videoCodec,
    required this.pixelFormat,
    required this.audioCodec,
    required this.sampleRateHz,
    required this.width,
    required this.height,
  });

  factory ProbeSummary.fromMediaInformation(MediaInformation? info) {
    String? videoCodec;
    String? pixelFormat;
    String? audioCodec;
    int? sampleRateHz;
    int? width;
    int? height;
    for (final s in info?.streams ?? const <StreamInformation>[]) {
      final props = s.allProperties ?? s.toJson();
      final streamType = (s.type ?? props['codec_type']?.toString() ?? '').toLowerCase();
      if (streamType == 'video' && videoCodec == null) {
        final codec = s.codec ?? props['codec_name']?.toString();
        videoCodec = codec?.toLowerCase();
        pixelFormat = props['pix_fmt']?.toString().toLowerCase();
        width = s.width ?? int.tryParse(props['width']?.toString() ?? '');
        height = s.height ?? int.tryParse(props['height']?.toString() ?? '');
      }
      if (streamType == 'audio' && audioCodec == null) {
        final codec = s.codec ?? props['codec_name']?.toString();
        audioCodec = codec?.toLowerCase();
        sampleRateHz = int.tryParse(s.sampleRate ?? props['sample_rate']?.toString() ?? '');
      }
    }
    return ProbeSummary(
      videoCodec: videoCodec,
      pixelFormat: pixelFormat,
      audioCodec: audioCodec,
      sampleRateHz: sampleRateHz,
      width: width,
      height: height,
    );
  }

  bool get isH264Yuv420pAac =>
      videoCodec == 'h264' && pixelFormat == 'yuv420p' && audioCodec == 'aac';
}

Future<ProbeSummary?> probeSummary(String path) async {
  try {
    final session = await FFprobeKit.getMediaInformationAsync(path);
    final info = session.getMediaInformation();
    if (info == null) return null;
    return ProbeSummary.fromMediaInformation(info);
  } catch (_) {
    return null;
  }
}

Future<String?> probeVideoCodec(String path) async {
  return (await probeSummary(path))?.videoCodec;
}

Future<String?> probePixelFormat(String path) async {
  return (await probeSummary(path))?.pixelFormat;
}

Future<int?> probeSampleRateHz(String path) async {
  return (await probeSummary(path))?.sampleRateHz;
}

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
