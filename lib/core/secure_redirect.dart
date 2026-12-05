// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

typedef RedirectHostAllowlist = bool Function(String host);

bool isHuggingFaceAuthHost(String host) {
  final h = host.toLowerCase();
  return h == 'huggingface.co' || h.endsWith('.huggingface.co');
}

bool isEmbeddingDownloadHost(String host) {
  final h = host.toLowerCase();
  return isHuggingFaceAuthHost(h) || h == 'modelscope.cn' || h.endsWith('.modelscope.cn');
}

bool isGeniusHost(String host) {
  final h = host.toLowerCase();
  return h == 'genius.com' || h.endsWith('.genius.com');
}

Uri requireSecureRedirectUri(Uri uri, RedirectHostAllowlist isAllowedHost) {
  final host = uri.host.toLowerCase();
  if (uri.scheme.toLowerCase() != 'https' || host.isEmpty || uri.userInfo.isNotEmpty) {
    throw const HttpException('Redirect target is not a safe HTTPS URL.');
  }
  if (!isAllowedHost(host)) {
    throw const HttpException('Redirect target host is not allowlisted.');
  }
  final address = InternetAddress.tryParse(host);
  if (address != null && (address.isLoopback || address.isLinkLocal)) {
    throw const HttpException('Redirect target is a local network address.');
  }
  return uri;
}

String? bearerTokenForHost(String token, String host, RedirectHostAllowlist isAllowedHost) {
  if (token.isEmpty) return null;
  if (!isAllowedHost(host.toLowerCase())) return null;
  return 'Bearer $token';
}

Future<HttpClientResponse> openFollowingSecureRedirects(
  HttpClient client,
  Uri initialUri, {
  required RedirectHostAllowlist isAllowedHost,
  Map<String, String> Function(Uri uri)? headersFor,
  int maxHops = 10,
  void Function()? checkCancelled,
}) async {
  var currentUri = requireSecureRedirectUri(initialUri, isAllowedHost);
  for (var hop = 0; hop < maxHops; hop++) {
    checkCancelled?.call();
    final request = await client.getUrl(currentUri);
    request.followRedirects = false;
    final headers = headersFor?.call(currentUri);
    headers?.forEach((k, v) => request.headers.set(k, v));
    final response = await request.close();
    final code = response.statusCode;
    if (code == 301 || code == 302 || code == 303 || code == 307 || code == 308) {
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      if (location == null || location.isEmpty) {
        throw HttpException('Redirect HTTP $code missing Location header');
      }
      currentUri = requireSecureRedirectUri(currentUri.resolve(location), isAllowedHost);
      continue;
    }
    return response;
  }
  throw const HttpException('Too many HTTP redirects');
}
