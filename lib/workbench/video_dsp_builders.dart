// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dsp_builders.dart';

const List<String> supportedVideoContainers = ['mp4', 'mkv', 'webm'];

const List<String> supportedVideoOps = [
  "Video Trim (Re-Encode)",
  "Video Rotate / Flip",
  "Video Scale / Resize",
  "Video Crop (Center)",
  "Mute Video (Drop Audio)",
  "Extract Audio (Video to M4A)",
  "Video Convert (Container)",
  "Mux Video + Audio",
];

String buildVideoCodecArgs(String container) {
  switch (container.toLowerCase()) {
    case 'webm':
      return '-c:v libvpx-vp9 -crf 30 -b:v 0 -pix_fmt yuv420p -c:a libopus -b:a 192k';
    case 'mp4':
      return '-c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart';
    default:
      return '-c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -b:a 192k';
  }
}

String buildVideoAudioCodecArgs(String container) {
  return container.toLowerCase() == 'webm' ? '-c:a libopus -b:a 192k' : '-c:a aac -b:a 192k';
}

// MP4-family outputs only (same set the forensics probe treats as
// faststart-relevant). -movflags belongs to the mov muxer; mkv/webm outputs
// stay flag-free. Returns the flag with a leading space, or empty.
String _mp4FaststartFlag(String outPath) {
  final ext = outPath.split('.').last.toLowerCase();
  return const {'mp4', 'm4a', 'm4b', 'mov'}.contains(ext) ? ' -movflags +faststart' : '';
}

String buildVideoRotateFilter({String rotate = "NONE", bool flipH = false, bool flipV = false}) {
  final parts = <String>[];
  switch (rotate) {
    case "90 CW":
      parts.add("transpose=1");
      break;
    case "180":
      parts.add("transpose=1,transpose=1");
      break;
    case "90 CCW":
      parts.add("transpose=2");
      break;
  }
  if (flipH) parts.add("hflip");
  if (flipV) parts.add("vflip");
  return parts.join(',');
}

int buildVideoScaleHeight(String resolution) {
  switch (resolution) {
    case "720p":
      return 720;
    case "480p":
      return 480;
    default:
      return 1080;
  }
}

String buildVideoCropFilter(String aspect) {
  switch (aspect) {
    case "4:3":
      return "crop='min(iw,ih*4/3)':'min(ih,iw*3/4)'";
    case "1:1":
      return "crop='min(iw,ih)':'min(iw,ih)'";
    case "9:16":
      return "crop='min(iw,ih*9/16)':'min(ih,iw*16/9)'";
    default:
      return "crop='min(iw,ih*16/9)':'min(ih,iw*9/16)'";
  }
}

String buildVideoOpSuffix(String op) {
  switch (op) {
    case "Video Trim (Re-Encode)":
      return "_trim";
    case "Video Rotate / Flip":
      return "_rot";
    case "Video Scale / Resize":
      return "_scale";
    case "Video Crop (Center)":
      return "_crop";
    case "Mute Video (Drop Audio)":
      return "_mute";
    case "Extract Audio (Video to M4A)":
      return "_m4a";
    case "Video Convert (Container)":
      return "_conv";
    case "Mux Video + Audio":
      return "_mux";
    default:
      return "_mod";
  }
}

String buildClipVideoArgs({
  required String inputPath,
  required String outPath,
  required String startHms,
  required String endHms,
}) {
  validateMediaPath(inputPath, name: 'video input path');
  validateMediaPath(outPath, name: 'video output path');
  validateTimeHms(startHms, name: 'start time');
  validateTimeHms(endHms, name: 'end time');
  Duration parseHms(String s) {
    final p = s.split(':').map((e) => int.parse(e)).toList();
    return Duration(hours: p[0], minutes: p[1], seconds: p[2]);
  }
  final start = parseHms(startHms);
  final end = parseHms(endHms);
  if (end <= start) {
    throw StateError("ERR: END Must Exceed START.");
  }
  if (start > Duration.zero) {
    String two(int n) => n.toString().padLeft(2, '0');
    final diff = end - start;
    final diffFmt = "${two(diff.inHours)}:${two(diff.inMinutes.remainder(60))}:${two(diff.inSeconds.remainder(60))}";
    return '-y -ss $startHms -i "${escapeFfmpegPath(inputPath)}" -t $diffFmt -c copy -avoid_negative_ts make_zero${_mp4FaststartFlag(outPath)} "${escapeFfmpegPath(outPath)}"';
  } else {
    return '-y -i "${escapeFfmpegPath(inputPath)}" -to $endHms -c copy -avoid_negative_ts make_zero${_mp4FaststartFlag(outPath)} "${escapeFfmpegPath(outPath)}"';
  }
}

String buildVideoCommand({
  required String op,
  required String inputPath,
  required String outPath,
  int? durationMs,
  String startHms = "00:00:00",
  String endHms = "00:00:15",
  String rotate = "NONE",
  bool flipH = false,
  bool flipV = false,
  String scale = "1080p",
  String cropAspect = "16:9",
  String targetVideoFormat = "mp4",
  String? secondFilePath,
}) {
  validateMediaPath(inputPath, name: 'video input path');
  validateMediaPath(outPath, name: 'video output path');
  final parts = inputPath.split('.');
  final srcExt = parts.length > 1 ? parts.last.toLowerCase() : "";
  final container = supportedVideoContainers.contains(srcExt) ? srcExt : "mp4";
  final vcodecs = buildVideoCodecArgs(container);
  switch (op) {
    case "Video Trim (Re-Encode)": {
      validateTimeHms(startHms, name: 'start time');
      validateTimeHms(endHms, name: 'end time');
      final startText = startHms.trim();
      final endText = endHms.trim();
      Duration parseHms(String s) {
        final p = s.split(':').map((e) => int.parse(e)).toList();
        return Duration(hours: p[0], minutes: p[1], seconds: p[2]);
      }
      final start = parseHms(startText);
      final end = parseHms(endText);
      if (end <= start) throw StateError("ERR: END Must Exceed START.");
      if (durationMs != null && end.inMilliseconds > durationMs + 500) {
        String two(int n) => n.toString().padLeft(2, '0');
        final dur = Duration(milliseconds: durationMs);
        final fmt = "${two(dur.inHours)}:${two(dur.inMinutes.remainder(60))}:${two(dur.inSeconds.remainder(60))}";
        throw StateError("ERR: END Exceeds Source Duration ($fmt).");
      }
      return '-y -i "${escapeFfmpegPath(inputPath)}" -ss $startText -to $endText -map 0:v:0 -map 0:a? $vcodecs "${escapeFfmpegPath(outPath)}"';
    }
    case "Video Rotate / Flip": {
      final chain = buildVideoRotateFilter(rotate: rotate, flipH: flipH, flipV: flipV);
      if (chain.isEmpty) {
        throw StateError("ERR: NOTHING TO ROTATE OR FLIP. Pick a rotation or a flip first.");
      }
      return '-y -i "${escapeFfmpegPath(inputPath)}" -vf "$chain" -map 0:v:0 -map 0:a? $vcodecs "${escapeFfmpegPath(outPath)}"';
    }
    case "Video Scale / Resize":
      final h = buildVideoScaleHeight(scale);
      return '-y -i "${escapeFfmpegPath(inputPath)}" -vf "scale=-2:$h" -map 0:v:0 -map 0:a? $vcodecs "${escapeFfmpegPath(outPath)}"';
    case "Video Crop (Center)":
      final crop = buildVideoCropFilter(cropAspect);
      return '-y -i "${escapeFfmpegPath(inputPath)}" -vf "$crop,scale=trunc(iw/2)*2:trunc(ih/2)*2" -map 0:v:0 -map 0:a? $vcodecs "${escapeFfmpegPath(outPath)}"';
    case "Mute Video (Drop Audio)":
      return '-y -i "${escapeFfmpegPath(inputPath)}" -map 0:v:0 -c:v copy${_mp4FaststartFlag(outPath)} "${escapeFfmpegPath(outPath)}"';
    case "Extract Audio (Video to M4A)":
      return '-y -i "${escapeFfmpegPath(inputPath)}" -vn -c:a aac -b:a 256k${_mp4FaststartFlag(outPath)} "${escapeFfmpegPath(outPath)}"';
    case "Video Convert (Container)": {
      final targetCodecs = buildVideoCodecArgs(targetVideoFormat);
      return '-y -i "${escapeFfmpegPath(inputPath)}" -map 0:v:0 -map 0:a? $targetCodecs "${escapeFfmpegPath(outPath)}"';
    }
    case "Mux Video + Audio": {
      if (secondFilePath == null || secondFilePath.isEmpty) {
        throw StateError("ERR: MOUNT SECOND MEDIA FIRST (AUDIO TRACK).");
      }
      validateMediaPath(secondFilePath, name: 'secondary audio path');
      final acodec = buildVideoAudioCodecArgs(container);
      return '-y -i "${escapeFfmpegPath(inputPath)}" -i "${escapeFfmpegPath(secondFilePath)}" -map 0:v:0 -map 1:a:0 -c:v copy $acodec -shortest${_mp4FaststartFlag(outPath)} "${escapeFfmpegPath(outPath)}"';
    }
    default:
      throw StateError("ERR: OP '$op' HAS NO VIDEO CHAIN.");
  }
}
