// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

const String _noCookiesHint = 'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN). Do not retry; a retry loop will not clear the wall.';
const String _cookiesHint = 'YouTube rejected the imported cookies — solve the check in a browser on this network, re-export cookies.txt, then import again.';

// Remedies for the bridge's typed error taxonomy (bridge.py: bot_wall /
// age_restricted / unavailable / parse_failed / rate_limited /
// extraction_failed). The bot-wall remedy is cookie import, never a retry
// loop; rate-limited is a wait, never a challenge to solve.
const Map<String, String> _typedRemedies = <String, String>{
  'age_restricted': 'This video is age-restricted. Import cookies from a signed-in account to view it.',
  'unavailable': 'This video is unavailable (removed, private, or blocked in your region). Check the link and try a different video.',
  'parse_failed': 'YouTube changed its page format and the extractor could not read it. Update yt-dlp and try again.',
  'rate_limited': 'YouTube is rate-limiting requests. Wait a few minutes and try again.',
  'extraction_failed': 'Extraction failed. Try again; if it keeps failing, update yt-dlp.',
};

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

bool isYouTubeTypedErrorHint(String message) => isYouTubeBotCheckHint(message) || _typedRemedies.values.contains(message);

String? youTubeErrorHintForCode(String? errorCode, {required bool cookiesInstalled}) {
  if (errorCode == null) return null;
  if (errorCode == 'bot_wall') return cookiesInstalled ? _cookiesHint : _noCookiesHint;
  return _typedRemedies[errorCode];
}

String? youTubeBotCheckHint(String message, {required bool cookiesInstalled}) {
  if (!isYouTubeBotCheckError(message)) return null;
  return cookiesInstalled ? _cookiesHint : _noCookiesHint;
}

String formatGrabberError(String message, {required bool cookiesInstalled, String? errorCode}) {
  final typed = youTubeErrorHintForCode(errorCode, cookiesInstalled: cookiesInstalled);
  if (typed != null) return typed;
  return youTubeBotCheckHint(message, cookiesInstalled: cookiesInstalled) ?? 'ERR: $message';
}

String formatGrabberJobDisplay(String message) {
  if (isYouTubeTypedErrorHint(message) || message.startsWith('ERR:')) return message;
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
