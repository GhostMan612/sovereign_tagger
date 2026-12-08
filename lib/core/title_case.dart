// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// Kid3TitleCase — direct Dart port of toTitleCase() from Kid3's
// TitleCase.qml (KDE/kid3, src/qml/script/TitleCase.qml), master
// 4796d9cfe6ef84c260e6528b8c933cff93efc69f (2026-12-07), blob
// 344f3ac65cc169018bb043d089045f2520347a97, re-verified live via gh api
// 2026-12-07 (byte-identical to the REA pass-2 mirror).
//
// The QML file itself is LGPLv3, but the toTitleCase() function inside it
// is MIT-licensed — the header comment attributes it to John Gruber
// (original, daringfireball.net, 10 May 2008) via John Resig (ported to
// JavaScript, 21 May 2008), "License:
// https://www.opensource.org/licenses/mit-license.php", adapted for audio
// tags by Urs Fleisch, 12 Apr 2020. The MIT notice is reproduced in full
// below, per the license condition. Only the MIT function is ported here —
// none of the LGPLv3 script around it (consideredTags / consideredFrames /
// doWork) and none of Kid3's C++.
//
// The MIT License
//
// Copyright (c) 2008 John Gruber
// Copyright (c) 2008 John Resig
//
// Permission is hereby granted, free of charge, to any person obtaining a
// copy of this software and associated documentation files (the
// "Software"), to deal in the Software without restriction, including
// without limitation the rights to use, copy, modify, merge, publish,
// distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to
// the following conditions:
//
// The above copyright notice and this permission notice shall be included
// in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
// OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
// MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
// IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
// CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
// TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
// SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
//
// Porting notes (Dart vs the QML JavaScript):
// - Faithful line-for-line port: same small-words list, same sentence
//   splitting, same acronym guard ([A-Za-z].[A-Za-z] words are left
//   alone), same first/last-word capitalisation, same dash rule, same
//   post-processing (vs./v. handling, possessive 's, AT&T/Q&A uppercasing).
// - ONE deliberate deviation: the QML post-processing also lowercases
//   `\b(de|von|van|feat|n|http://)\b`. This port drops `feat` from that
//   list (`de|von|van|n|http://` only). Kid3 lowering "Feat." to "feat."
//   would fight Sentinel's locked `ft. X & Y` marker rule (Sentinel
//   canonicalises feat markers itself in SentinelPolicy); the de/von/van
//   lowercasing is kept because it does not conflict with any locked rule.
// - Kid3's AllFirstLettersUppercase default (formatconfig.cpp:42) is NOT
//   adopted: it contradicts the locked Sentinel policy. This utility is
//   standalone and is NOT wired into Sentinel naming — Sentinel keeps its
//   own titleCase() (lib/core/sentinel_policy.dart) with its own closed
//   small-words list. Adopting this function for Sentinel naming would
//   change the locked policy and is a Glenn decision, not taken here.
// - ALL-CAPS words pass through unchanged (the word regex can only match
//   a trailing letter of an all-caps run, and capitalising it is a no-op);
//   that is the Gruber algorithm's behaviour, preserved here, not a bug
//   introduced by the port.

class Kid3TitleCase {
  static const String smallWordsPattern =
      r'(a|an|and|as|at|but|by|en|for|if|in|of|on|or|the|to|v[.]?|via|vs[.]?)';

  static const String _punct =
      "([!\"#\$%&'()*+,./:;<=>?@[\\\\\\]^_`{|}~-]*)";

  static const List<String> unmodifiableWords = ['Pi-hsien'];

  static final RegExp _split = RegExp(r'[:.;?!] |(?: |^)["«]');

  static final RegExp _word = RegExp(r"\b([A-Za-z][a-z.'`()\u2019]*)\b");

  static final RegExp _acronym = RegExp(r'[A-Za-z]\.[A-Za-z]');

  static final RegExp _smallWord =
      RegExp(r'\b' + smallWordsPattern + r'\b', caseSensitive: false);

  static final RegExp _smallWordAtStart =
      RegExp('^$_punct$smallWordsPattern\\b', caseSensitive: false);

  static final RegExp _smallWordAfterDash = RegExp(
      r'([-\u2013\u2014]\s+)' + _punct + smallWordsPattern + r'\b',
      caseSensitive: false);

  static final RegExp _smallWordAtEnd =
      RegExp(r'\b' + smallWordsPattern + _punct + r'$', caseSensitive: false);

  static final RegExp _versus = RegExp(r' V(s?)\. ', caseSensitive: false);

  static final RegExp _possessiveS =
      RegExp(r"(['`\u2019])S\b", caseSensitive: false);

  // NOTE: `feat` deliberately omitted from Kid3's
  // `\b(de|von|van|feat|n|http://)\b` lowercasing — see the header.
  static final RegExp _lowerParticles =
      RegExp(r'\b(de|von|van|n|http://)\b', caseSensitive: false);

  static final RegExp _upperAcronyms =
      RegExp(r'\b(AT&T|Q&A|OYF\u2019N)\b', caseSensitive: false);

  static String _capitalize(String word) {
    if (word.isEmpty) return word;
    return '${word[0].toUpperCase()}${word.substring(1)}';
  }

  static String _titleCasePart(String part) {
    if (unmodifiableWords.contains(part)) return part;
    var s = part.replaceAllMapped(_word, (m) {
      final all = m[1]!;
      return _acronym.hasMatch(all) ? all : _capitalize(all);
    });
    s = s.replaceAllMapped(
        _smallWord, (m) => m[0]!.toLowerCase());
    s = s.replaceAllMapped(_smallWordAtStart,
        (m) => '${m[1]}${_capitalize(m[2]!)}');
    s = s.replaceAllMapped(_smallWordAfterDash,
        (m) => '${m[1]}${m[2]}${_capitalize(m[3]!)}');
    s = s.replaceAllMapped(_smallWordAtEnd, (m) => _capitalize(m[0]!));
    return s;
  }

  /// English title case per the Gruber/Resig algorithm as adapted by Kid3.
  /// Standalone utility — NOT wired into Sentinel naming (see header).
  static String toTitleCase(String title) {
    final parts = <String>[];
    var index = 0;
    for (final m in _split.allMatches(title)) {
      parts.add(_titleCasePart(title.substring(index, m.start)));
      parts.add(m[0]!);
      index = m.end;
    }
    parts.add(_titleCasePart(title.substring(index)));
    return parts
        .join('')
        .replaceAllMapped(_versus, (m) => ' v${m[1]}. ')
        .replaceAllMapped(_possessiveS, (m) => '${m[1]}s')
        .replaceAllMapped(_lowerParticles, (m) => m[0]!.toLowerCase())
        .replaceAllMapped(_upperAcronyms, (m) => m[0]!.toUpperCase());
  }
}
