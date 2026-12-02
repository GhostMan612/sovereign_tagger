// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

const String _noCookiesHint = 'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN) or retry later.';
const String _cookiesHint = 'YouTube rejected the imported cookies — solve the check in a browser on this network, re-export cookies.txt, then import again.';

final List<RegExp> _botCheckSignatures = <RegExp>[
  RegExp(r"Sign in to confirm you(?:’|')re not a bot", caseSensitive: false),
  RegExp(r'android.*player.*not available', caseSensitive: false),
  RegExp(r'confirm you are not a bot', caseSensitive: false),
  RegExp(r'bot verification', caseSensitive: false),
];

bool isYouTubeBotCheckError(String message) {
  final decoded = _decodeEscapes(message);
  return _botCheckSignatures.any((pattern) => pattern.hasMatch(decoded));
}

bool isYouTubeBotCheckHint(String message) => message == _noCookiesHint || message == _cookiesHint;

String? youTubeBotCheckHint(String message, {required bool cookiesInstalled}) {
  if (!isYouTubeBotCheckError(message)) return null;
  return cookiesInstalled ? _cookiesHint : _noCookiesHint;
}

String formatGrabberError(String message, {required bool cookiesInstalled}) {
  return youTubeBotCheckHint(message, cookiesInstalled: cookiesInstalled) ?? 'ERR: $message';
}

String formatGrabberJobDisplay(String message) {
  if (isYouTubeBotCheckHint(message) || message.startsWith('ERR:')) return message;
  return 'ERR: $message';
}

String _decodeEscapes(String message) {
  if (!message.contains(r'\u')) return message;
  try {
    return jsonDecode('"$message"') as String;
  } catch (_) {
    return message;
  }
}
