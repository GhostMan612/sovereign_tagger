// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'model_digest.dart';
import 'model_download.dart';
import 'secure_redirect.dart';
import 'storage_client.dart';

class WhisperModel {
  static const String fileName = 'ggml-base.en.bin';
  static const String downloadUrl = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin';
  static const int expectedBytes = 147964211;
  static const int minBytes = expectedBytes;
  static const String expectedSha256 = 'a03779c86df3323075f5e796cb2ce5029f00ec8869eee3fdfb897afe36c6d002';

  static bool _prepareCanceled = false;
  static HttpClient? _activeClient;
  static Future<File>? _pendingEnsure;

  static HttpClient Function()? httpClientFactoryForTest;
  static int? expectedBytesForTest;
  static String? expectedSha256ForTest;

  static int get _effectiveExpectedBytes => expectedBytesForTest ?? expectedBytes;
  static String get _effectiveExpectedSha256 => expectedSha256ForTest ?? expectedSha256;

  static Future<File> file() async {
    final dir = Directory('${(await getApplicationSupportDirectory()).path}/whisper_model');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return File('${dir.path}/$fileName');
  }

  static Future<bool> isReady() async {
    final f = await file();
    return ModelDigest.matches(f, bytes: _effectiveExpectedBytes, sha256Hex: _effectiveExpectedSha256);
  }

  static Future<File> ensure({void Function(String stage, double progress)? onProgress}) {
    return _pendingEnsure ??= _ensureOnce(onProgress).whenComplete(() => _pendingEnsure = null);
  }

  static Future<File> _ensureOnce(void Function(String stage, double progress)? onProgress) async {
    final target = await file();
    if (await ModelDigest.matches(target, bytes: _effectiveExpectedBytes, sha256Hex: _effectiveExpectedSha256)) return target;
    int? freeBytes;
    try {
      freeBytes = await StorageClient.getFreeSpaceBytes(path: target.parent.path);
    } catch (_) {}
    final requiredBytes = _effectiveExpectedBytes * 2;
    if (freeBytes != null && freeBytes < requiredBytes) {
      throw Exception(
        'Insufficient free space for the Whisper model: need $requiredBytes bytes (2x the model size), have $freeBytes.',
      );
    }
    _prepareCanceled = false;

    try {
      final data = await rootBundle.load('assets/models/$fileName');
      if (data.lengthInBytes == expectedBytes) {
        onProgress?.call('Verifying bundled Whisper model', 0);
        await ModelDigest.installBytes(
          target,
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          expectedBytes: expectedBytes,
          sha256Hex: expectedSha256,
        );
        return target;
      }
    } on FlutterError {
      // Most installations fetch Whisper on demand rather than bundling it.
    }

    final part = File('${target.path}.part');
    final client = (httpClientFactoryForTest?.call() ?? HttpClient())..connectionTimeout = const Duration(seconds: 20);
    _activeClient = client;
    try {
      var resumeFrom = 0;
      if (part.existsSync()) {
        final existingLength = part.lengthSync();
        if (existingLength == _effectiveExpectedBytes) {
          try {
            await ModelDigest.installVerifiedPart(
              target,
              part,
              expectedBytes: _effectiveExpectedBytes,
              sha256Hex: _effectiveExpectedSha256,
            );
            _prepareCanceled = false;
            return target;
          } catch (_) {
            try {
              if (part.existsSync()) part.deleteSync();
            } catch (_) {}
          }
        } else if (existingLength > _effectiveExpectedBytes) {
          try {
            part.deleteSync();
          } catch (_) {}
        } else if (existingLength > 0) {
          resumeFrom = existingLength;
        }
      }
      var rangeFrom = resumeFrom;
      Future<HttpClientResponse> fetch() {
        return openFollowingSecureRedirects(
          client,
          Uri.parse(downloadUrl),
          isAllowedHost: isHuggingFaceAuthHost,
          headersFor: (uri) {
            final headers = <String, String>{HttpHeaders.userAgentHeader: 'SovereignTagger/2.0'};
            if (rangeFrom > 0) headers[HttpHeaders.rangeHeader] = 'bytes=$rangeFrom-';
            return headers;
          },
          checkCancelled: () {
            if (_prepareCanceled) throw const HttpException('Model preparation canceled');
          },
        );
      }

      var response = await ModelDownloadTimeouts.timedRequest(fetch());
      if (response.statusCode == 416 && rangeFrom > 0) {
        try {
          if (part.existsSync()) part.deleteSync();
        } catch (_) {}
        rangeFrom = 0;
        response = await ModelDownloadTimeouts.timedRequest(fetch());
      }
      if (response.statusCode != 200 && response.statusCode != 206) {
        throw HttpException('Model download failed: HTTP ${response.statusCode}');
      }
      final append = response.statusCode == 206 && rangeFrom > 0;
      final total = append && response.contentLength >= 0
          ? rangeFrom + response.contentLength
          : response.contentLength;
      var received = append ? rangeFrom : 0;
      final sink = part.openWrite(mode: append ? FileMode.append : FileMode.write);
      try {
        await for (final chunk in ModelDownloadTimeouts.timedBody(response)) {
          if (_prepareCanceled) throw HttpException('Model preparation canceled');
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress?.call('Downloading model', received / total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      try {
        await ModelDigest.installVerifiedPart(
          target,
          part,
          expectedBytes: _effectiveExpectedBytes,
          sha256Hex: _effectiveExpectedSha256,
        );
      } catch (e) {
        try {
          if (part.existsSync()) part.deleteSync();
        } catch (_) {}
        rethrow;
      }
      _prepareCanceled = false;
      return target;
    } catch (e) {
      if (_prepareCanceled) {
        throw HttpException('Model preparation canceled');
      }
      rethrow;
    } finally {
      client.close(force: true);
      if (identical(_activeClient, client)) _activeClient = null;
    }
  }

  static Future<void> cancelPrepare() async {
    _prepareCanceled = true;
    _activeClient?.close(force: true);
  }
}
