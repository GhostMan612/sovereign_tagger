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
    expect(hint, 'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN) or retry later.');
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
      'YouTube requested bot verification — import a fresh cookies.txt above (COOKIE LOGIN) or retry later.',
    );
    expect(
      formatGrabberJobDisplay(formatGrabberError('Network fault', cookiesInstalled: false)),
      'ERR: Network fault',
    );
    expect(formatGrabberJobDisplay('ERR: Save failed'), 'ERR: Save failed');
  });
}
