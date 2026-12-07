// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';

// Download timeouts modelled on the Seal behavioral spec; fresh implementation, no Seal source used.

class ModelDownloadTimeouts {
  const ModelDownloadTimeouts._();

  /// Max time to resolve the download URL and receive response headers.
  /// This is the check half of the download: Tagger's model downloads have
  /// no separate version-check call, so the request phase (redirect
  /// resolution + headers) is the part that must never hang unbounded.
  static const Duration requestTimeout = Duration(seconds: 30);

  /// Max silence between body chunks before a stalled transfer aborts.
  /// A live transfer on a slow link still emits chunks far more often
  /// than this; 30 s of zero bytes is a genuine stall, not slowness.
  static const Duration readTimeout = Duration(seconds: 30);

  static Duration? requestTimeoutForTest;
  static Duration? readTimeoutForTest;

  static Duration get effectiveRequestTimeout => requestTimeoutForTest ?? requestTimeout;
  static Duration get effectiveReadTimeout => readTimeoutForTest ?? readTimeout;

  static Future<HttpClientResponse> timedRequest(Future<HttpClientResponse> request) {
    return request.timeout(
      effectiveRequestTimeout,
      onTimeout: () => throw const HttpException('Model download request timed out'),
    );
  }

  static Stream<List<int>> timedBody(HttpClientResponse response) {
    return response.timeout(
      effectiveReadTimeout,
      onTimeout: (sink) => sink.addError(const HttpException('Model download stalled: no data received')),
    );
  }
}
