// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/youtube_error_hint.dart';

void main() {
  const rawBotCheck = 'ERROR: [youtube] XM6U05Py0VY: Sign in to confirm you’re not a bot. '
      'Use --cookies-from-browser or --cookies for the authentication. '
      'See https://github.com/yt-dlp/yt-dlp/wiki/FAQ#how-do-i-pass-cookies-to-yt-dlp';

  test('bot check without installed cookies maps to actionable import hint', () {
    final hint = youTubeBotCheckHint(rawBotCheck, cookiesInstalled: false);
    expect(hint, 'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN). Do not retry; a retry loop will not clear the wall.');
    expect(hint, isNotNull);
    expect(hint, isNot(contains('github.com')));
    expect(isYouTubeBotCheckHint(hint!), isTrue);
  });

  test('bot check with installed cookies maps to fresh-cookie hint', () {
    final hint = youTubeBotCheckHint(rawBotCheck, cookiesInstalled: true);
    expect(hint, 'YouTube rejected the imported cookies — solve the check in a browser on this network, re-export cookies.txt, then import again.');
    expect(hint, isNotNull);
    expect(hint, isNot(contains('github.com')));
    expect(isYouTubeBotCheckHint(hint!), isTrue);
  });

  test('escaped apostrophe variant is recognized', () {
    expect(
      isYouTubeBotCheckError(r'Sign in to confirm you\u2019re not a bot'),
      isTrue,
    );
  });

  test('non-bot errors pass through unchanged', () {
    expect(
      formatGrabberError('HTTP Error 403: Forbidden', cookiesInstalled: false),
      'ERR: HTTP Error 403: Forbidden',
    );
    expect(
      formatGrabberError('HTTP Error 403: Forbidden', cookiesInstalled: true),
      'ERR: HTTP Error 403: Forbidden',
    );
    expect(youTubeBotCheckHint('HTTP Error 403: Forbidden', cookiesInstalled: false), isNull);
    expect(isYouTubeBotCheckHint('ERR: HTTP Error 403: Forbidden'), isFalse);
  });

  test('job display avoids duplicate ERR prefix and keeps hints exact', () {
    expect(
      formatGrabberJobDisplay(formatGrabberError(rawBotCheck, cookiesInstalled: false)),
      'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN). Do not retry; a retry loop will not clear the wall.',
    );
    expect(
      formatGrabberJobDisplay(formatGrabberError('Network fault', cookiesInstalled: false)),
      'ERR: Network fault',
    );
    expect(formatGrabberJobDisplay('ERR: Save failed'), 'ERR: Save failed');
  });

  test('typed bot_wall code maps to the cookie-import hint, not a retry', () {
    expect(
      youTubeErrorHintForCode('bot_wall', cookiesInstalled: false),
      'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN). Do not retry; a retry loop will not clear the wall.',
    );
    expect(
      youTubeErrorHintForCode('bot_wall', cookiesInstalled: true),
      'YouTube rejected the imported cookies — solve the check in a browser on this network, re-export cookies.txt, then import again.',
    );
    expect(
      formatGrabberError('opaque bridge failure', cookiesInstalled: false, errorCode: 'bot_wall'),
      contains('cookies.txt'),
    );
  });

  test('typed rate_limited code is a wait, never a challenge', () {
    expect(
      youTubeErrorHintForCode('rate_limited', cookiesInstalled: false),
      'YouTube is rate-limiting requests. Wait a few minutes and try again.',
    );
    expect(
      formatGrabberError('HTTP Error 429: Too Many Requests', cookiesInstalled: false, errorCode: 'rate_limited'),
      isNot(contains('bot')),
    );
    expect(
      formatGrabberError('HTTP Error 429: Too Many Requests', cookiesInstalled: false, errorCode: 'rate_limited'),
      isNot(contains('captcha')),
    );
  });

  test('typed codes map to their own remedies', () {
    expect(
      youTubeErrorHintForCode('age_restricted', cookiesInstalled: false),
      contains('age-restricted'),
    );
    expect(
      youTubeErrorHintForCode('unavailable', cookiesInstalled: false),
      contains('unavailable'),
    );
    expect(
      youTubeErrorHintForCode('parse_failed', cookiesInstalled: false),
      contains('Update yt-dlp'),
    );
    expect(
      youTubeErrorHintForCode('extraction_failed', cookiesInstalled: false),
      contains('update yt-dlp'),
    );
    expect(youTubeErrorHintForCode('not_a_code', cookiesInstalled: false), isNull);
    expect(youTubeErrorHintForCode(null, cookiesInstalled: false), isNull);
  });

  test('unknown code falls back to the regex path', () {
    expect(
      formatGrabberError(rawBotCheck, cookiesInstalled: false, errorCode: 'not_a_code'),
      'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN). Do not retry; a retry loop will not clear the wall.',
    );
    expect(
      formatGrabberError('Network fault', cookiesInstalled: false, errorCode: 'not_a_code'),
      'ERR: Network fault',
    );
  });

  test('typed hints survive job display without an ERR prefix', () {
    for (final code in <String>['bot_wall', 'age_restricted', 'unavailable', 'parse_failed', 'rate_limited']) {
      final hint = youTubeErrorHintForCode(code, cookiesInstalled: false)!;
      expect(isYouTubeTypedErrorHint(hint), isTrue);
      expect(formatGrabberJobDisplay(hint), hint);
    }
  });
}
