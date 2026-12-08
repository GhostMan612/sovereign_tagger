// Kid3TitleCase tests — direct port of toTitleCase() from Kid3's
// TitleCase.qml (lib/core/title_case.dart). Expected values below are the
// Gruber/Resig algorithm's behaviour, quirks included: ALL-CAPS words pass
// through unchanged, lowercase acronyms stay lowercase, and `feat` is NOT
// lowercased (the port's one deliberate deviation from Kid3 — Sentinel's
// `ft.` marker rule owns feat handling).
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/title_case.dart';

void main() {
  test('small-words list is Kid3\'s list verbatim', () {
    expect(Kid3TitleCase.smallWordsPattern,
        r'(a|an|and|as|at|but|by|en|for|if|in|of|on|or|the|to|v[.]?|via|vs[.]?)');
  });

  test('small words stay lowercase mid-title, first word capitalised', () {
    expect(Kid3TitleCase.toTitleCase('the lord of the rings'),
        'The Lord of the Rings');
    expect(Kid3TitleCase.toTitleCase('a tale of two cities'),
        'A Tale of Two Cities');
    expect(Kid3TitleCase.toTitleCase('a bridge to nowhere'),
        'A Bridge to Nowhere');
  });

  test('a small word at the end is capitalised', () {
    expect(Kid3TitleCase.toTitleCase('something to believe in'),
        'Something to Believe In');
    expect(Kid3TitleCase.toTitleCase('the world of'), 'The World Of');
  });

  test('vs. and v. collapse to lowercase', () {
    expect(Kid3TitleCase.toTitleCase('war vs. peace'), 'War vs. Peace');
    expect(Kid3TitleCase.toTitleCase('war v. peace'), 'War v. Peace');
  });

  test('sentence split re-capitalises after . : ; ? !', () {
    expect(Kid3TitleCase.toTitleCase('hello world. the sequel'),
        'Hello World. The Sequel');
    expect(Kid3TitleCase.toTitleCase('hello: the world'), 'Hello: The World');
  });

  test('small word after a dash is capitalised', () {
    expect(Kid3TitleCase.toTitleCase('love - the way'), 'Love - The Way');
  });

  test('hyphenated words capitalise both halves', () {
    expect(Kid3TitleCase.toTitleCase('well-known fact'), 'Well-Known Fact');
  });

  test('apostrophes and possessives', () {
    expect(Kid3TitleCase.toTitleCase("don't stop believin'"),
        "Don't Stop Believin'");
    expect(Kid3TitleCase.toTitleCase("james' song"), "James' Song");
    expect(Kid3TitleCase.toTitleCase("the beatles' abbey road"),
        "The Beatles' Abbey Road");
    expect(Kid3TitleCase.toTitleCase("rock 'n' roll"), "Rock 'n' Roll");
  });

  test('name particles stay lowercase mid-title', () {
    expect(Kid3TitleCase.toTitleCase('ludwig van beethoven'),
        'Ludwig van Beethoven');
  });

  test('AT&T and Q&A are uppercased', () {
    expect(Kid3TitleCase.toTitleCase('at&t rocks'), 'AT&T Rocks');
    expect(Kid3TitleCase.toTitleCase('q&a session'), 'Q&A Session');
  });

  test('feat is NOT lowercased (Sentinel owns the feat marker)', () {
    expect(Kid3TitleCase.toTitleCase('song feat. x'), 'Song Feat. X');
  });

  test('acronym guard: dotted lowercase stays, ALL-CAPS passes through', () {
    // 'u.s.A.' is the algorithm's own quirk, confirmed against the original
    // JS: the acronym guard keeps 'u.s.a' in the word pass, but the
    // end-of-part rule then capitalises the trailing small word 'a'.
    expect(Kid3TitleCase.toTitleCase('u.s.a. today'), 'u.s.A. Today');
    expect(Kid3TitleCase.toTitleCase('NASA reports'), 'NASA Reports');
    expect(Kid3TitleCase.toTitleCase("IT'S ALIVE"), "IT's ALIVE");
  });

  test('unmodifiable words are left alone only in exact case', () {
    expect(Kid3TitleCase.toTitleCase('Pi-hsien'), 'Pi-hsien');
    expect(Kid3TitleCase.toTitleCase('pi-hsien'), 'Pi-Hsien');
  });

  test('empty input stays empty', () {
    expect(Kid3TitleCase.toTitleCase(''), '');
    expect(Kid3TitleCase.toTitleCase('   '), '   ');
  });
}
