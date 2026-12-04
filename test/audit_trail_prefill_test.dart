// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_forge.dart';
import 'package:sovereign_tagger/tabs/tab_grabber.dart';

void main() {
  group('TabForge.filterMountPrefill', () {
    const prefill = <String, String>{
      'TITLE': 'Prefill Title',
      'ARTIST': 'Prefill Artist',
      'ALBUM': 'Prefill Album',
      'TRACK': '3',
    };
    final emptyCurrent = <String, String>{'TITLE': '', 'ARTIST': '', 'ALBUM': '', 'TRACK': ''};
    final flatRevisions = <String, int>{'TITLE': 1, 'ARTIST': 1, 'ALBUM': 1, 'TRACK': 1};

    Map<String, String> filter({
      Map<String, String> prefill = prefill,
      Map<String, String> current = const {},
      Map<String, int> revisions = const {},
      Map<String, int> baseline = const {},
    }) =>
        TabForge.filterMountPrefill(
          prefill: prefill,
          current: current.isEmpty ? emptyCurrent : current,
          revisions: revisions.isEmpty ? flatRevisions : revisions,
          baseline: baseline.isEmpty ? flatRevisions : baseline,
        );

    test('fills every empty untouched field', () {
      expect(filter(), prefill);
    });

    test('keeps a usable title and artist, fills the rest', () {
      final result = filter(current: <String, String>{'TITLE': 'Real Title', 'ARTIST': 'Real Artist', 'ALBUM': '', 'TRACK': ''});
      expect(result, <String, String>{'ALBUM': 'Prefill Album', 'TRACK': '3'});
    });

    test('overwrites unusable names', () {
      final result = filter(current: <String, String>{'TITLE': 'Unknown', 'ARTIST': 'Track 07', 'ALBUM': '', 'TRACK': ''});
      expect(result['TITLE'], 'Prefill Title');
      expect(result['ARTIST'], 'Prefill Artist');
    });

    test('keeps a filled non-name field', () {
      final result = filter(current: <String, String>{'TITLE': '', 'ARTIST': '', 'ALBUM': 'Kept Album', 'TRACK': ''});
      expect(result.containsKey('ALBUM'), isFalse);
      expect(result['TITLE'], 'Prefill Title');
    });

    test('skips a field edited since the mount started', () {
      final result = filter(
        revisions: <String, int>{'TITLE': 1, 'ARTIST': 1, 'ALBUM': 2, 'TRACK': 1},
      );
      expect(result.containsKey('ALBUM'), isFalse);
      expect(result['TITLE'], 'Prefill Title');
      expect(result['TRACK'], '3');
    });

    test('skips blank values and unknown keys', () {
      final result = filter(prefill: <String, String>{'TITLE': '   ', 'ALBUM': 'Prefill Album', 'BPM': '120'});
      expect(result, <String, String>{'ALBUM': 'Prefill Album'});
    });

    test('trims an applied value', () {
      final result = filter(prefill: <String, String>{'ALBUM': '  Prefill Album  '});
      expect(result, <String, String>{'ALBUM': 'Prefill Album'});
    });
  });

  group('playlistFinishedMessage', () {
    test('reports the legacy ready message when nothing failed', () {
      expect(
        playlistFinishedMessage(3, const []),
        '3 Tracks Ready Below. Nothing Is Saved Until You Say So.',
      );
    });

    test('reports ready and failed counts with the failure titles', () {
      expect(
        playlistFinishedMessage(2, [
          {'title': 'Gone Song', 'error': 'Private video'},
        ]),
        '2 Ready, 1 Failed. Nothing Is Saved Until You Say So.\nFailed: Gone Song',
      );
    });

    test('lists every failure title', () {
      expect(
        playlistFinishedMessage(1, [
          {'title': 'First Failure', 'playlist_index': 2, 'error': 'boom'},
          {'title': 'Second Failure', 'playlist_index': 5, 'error': 'gone'},
        ]),
        '1 Ready, 2 Failed. Nothing Is Saved Until You Say So.\nFailed: First Failure, Second Failure',
      );
    });

    test('names a titleless failure instead of dropping it', () {
      expect(
        playlistFinishedMessage(0, [
          {'title': '', 'error': 'downloaded file not found: '},
        ]),
        '0 Ready, 1 Failed. Nothing Is Saved Until You Say So.\nFailed: Untitled track',
      );
    });
  });
}
