// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

class YtdlpDownloadResult {
  const YtdlpDownloadResult({required this.status, required this.jobId, this.message = "", this.errorCode, this.remedy});

  factory YtdlpDownloadResult.fromJson(Map<String, dynamic> json) {
    return YtdlpDownloadResult(
      status: json["status"]?.toString() ?? "error",
      jobId: json["jobId"]?.toString() ?? "",
      message: json["message"]?.toString() ?? "Unknown yt-dlp error",
      errorCode: json["error_code"]?.toString(),
      remedy: json["remedy"]?.toString(),
    );
  }

  factory YtdlpDownloadResult.malformed(String raw) {
    return YtdlpDownloadResult(status: "error", jobId: "", message: "Unparseable bridge reply: $raw");
  }

  final String status;
  final String jobId;
  final String message;
  final String? errorCode;
  final String? remedy;

  bool get isSuccess => status == "success";
  bool get isCanceled => status == "canceled";
  bool get isError => status == "error";
}

class YtdlpClient {
  const YtdlpClient({this.channel = const MethodChannel("com.sovereign.tagger/ytdlp")});

  final MethodChannel channel;

  Future<YtdlpDownloadResult> downloadMedia({required String url, required String formatId, required String jobId, required String optionsJson}) async {
    final raw = await channel.invokeMethod("downloadMedia", {"url": url, "formatId": formatId, "jobId": jobId, "optionsJson": optionsJson});
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is Map<String, dynamic>) return YtdlpDownloadResult.fromJson(decoded);
      if (decoded is Map) return YtdlpDownloadResult.fromJson(decoded.cast<String, dynamic>());
      return YtdlpDownloadResult.malformed(raw.toString());
    } on FormatException {
      return YtdlpDownloadResult.malformed(raw.toString());
    }
  }

  Future<void> cancelDownload(String jobId) async {
    await channel.invokeMethod("cancelDownload", {"jobId": jobId});
  }

  static Future<Map<String, dynamic>?> recoverFinishedData(Directory base, String jobId, String formatId, bool playlist) async {
    final prefix = "${jobId}_";
    final files = <File>[];
    await for (final entity in base.list()) {
      if (entity is File && p.basename(entity.path).startsWith(prefix)) {
        files.add(entity);
      }
    }
    if (files.isEmpty) return null;
    const note = "Download completion event lost — recovered from device storage.";
    if (formatId.contains("+")) {
      final video = files.where((f) => p.basename(f.path).startsWith("${jobId}_v.")).firstOrNull;
      final audio = files.where((f) => p.basename(f.path).startsWith("${jobId}_a.")).firstOrNull;
      if (video == null) return null;
      return {
        "filePath": video.path,
        "audioPath": audio?.path,
        "isSplit": true,
        "isPlaylist": false,
        "notes": [note],
        "info": <String, dynamic>{},
      };
    }
    if (playlist) {
      final indexed = <int, String>{};
      for (final file in files) {
        final name = p.basename(file.path);
        final match = RegExp("^${RegExp.escape(jobId)}_(\\d+)_").firstMatch(name);
        if (match != null) indexed[int.parse(match.group(1)!)] = file.path;
      }
      if (indexed.isEmpty) return null;
      final keys = indexed.keys.toList()..sort();
      return {
        "filePath": base.path,
        "items": [for (final key in keys) {"filePath": indexed[key], "info": <String, dynamic>{}}],
        "errors": <dynamic>[],
        "isSplit": false,
        "isPlaylist": true,
        "notes": [note],
        "info": <String, dynamic>{"title": ""},
      };
    }
    files.sort((a, b) => a.path.compareTo(b.path));
    return {
      "filePath": files.first.path,
      "isSplit": false,
      "isPlaylist": false,
      "notes": [note],
      "info": <String, dynamic>{},
    };
  }
}
