// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/tag_split_prefs.dart';

void main() {
  group('TagSplitPrefs defaults', () {
    test('artist exceptions ship AC/DC and +/-', () {
      expect(TagSplitPrefs.defaultExceptions, ['AC/DC', '+/-']);
      expect(
        const TagSplitPrefs.defaults().exceptionsStorage,
        'AC/DC | +/-',
      );
    });

    test('artist separators exclude & so duos never split', () {
      expect(
        TagSplitPrefs.defaultArtistSeparators.contains('&'),
        isFalse,
      );
      expect(
        TagSplitPrefs.defaultArtistSeparators.contains(','),
        isFalse,
      );
    });

    test('exceptions storage round-trips through |', () {
      expect(
        TagSplitPrefs.parseExceptionsStorage('AC/DC | +/-'),
        ['AC/DC', '+/-'],
      );
      expect(TagSplitPrefs.parseExceptionsStorage(''), isEmpty);
      expect(
        TagSplitPrefs.parseExceptionsStorage('  AC/DC  |  '),
        ['AC/DC'],
      );
    });

    test('fromStorage falls back to defaults on blank input', () {
      final prefs = TagSplitPrefs.fromStorage(
        artistSeparators: '',
        exceptions: null,
      );
      expect(
        prefs.artistSeparators,
        TagSplitPrefs.defaultArtistSeparators,
      );
      expect(prefs.exceptions, TagSplitPrefs.defaultExceptions);
    });
  });

  group('TagSplitter.split', () {
    test('splits on separators and trims parts', () {
      expect(
        TagSplitter.split('A; B / C', [';', '/']),
        ['A', 'B', 'C'],
      );
    });

    test('an exception survives a separator inside it', () {
      expect(
        TagSplitter.split(
          'AC/DC / Queen',
          ['/'],
          ['AC/DC'],
        ),
        ['AC/DC', 'Queen'],
      );
    });

    test('exception matching is case-insensitive and keeps the original case',
        () {
      expect(
        TagSplitter.split('ac/dc / Queen', ['/'], ['AC/DC']),
        ['ac/dc', 'Queen'],
      );
    });

    test('empty and whitespace-only values split to nothing', () {
      expect(TagSplitter.split('', [';']), isEmpty);
      expect(TagSplitter.split('   ', [';']), isEmpty);
    });

    test('no separators returns the whole value', () {
      expect(TagSplitter.split('A; B', []), ['A; B']);
    });

    test('empty parts are dropped', () {
      expect(TagSplitter.split('A;; B;', [';']), ['A', 'B']);
    });
  });

  group('field splitters', () {
    test('splitArtists keeps AC/DC whole and keeps duos whole', () {
      expect(
        TagSplitter.splitArtists('AC/DC; Queen'),
        ['AC/DC', 'Queen'],
      );
      expect(
        TagSplitter.splitArtists('Simon & Garfunkel'),
        ['Simon & Garfunkel'],
      );
    });

    test('splitComposers splits on slash and semicolon', () {
      expect(
        TagSplitter.splitComposers('A / B; C'),
        ['A', 'B', 'C'],
      );
    });

    test('splitGenres splits on comma, semicolon and slash', () {
      expect(
        TagSplitter.splitGenres('Rock, Pop; Jazz / Blues'),
        ['Rock', 'Pop', 'Jazz', 'Blues'],
      );
    });

    test('a caller exception list overrides the defaults', () {
      const prefs = TagSplitPrefs(exceptions: ['Tom & Jerry']);
      expect(
        TagSplitter.splitArtists('Tom & Jerry; Spike', prefs),
        ['Tom & Jerry', 'Spike'],
      );
    });
  });
}
