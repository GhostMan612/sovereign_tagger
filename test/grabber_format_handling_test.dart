// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/tabs/tab_grabber.dart';

void main() {
  test('null track_count parses as 0 instead of throwing', () {
    expect(grabberPlaylistTrackCount(null), 0);
    expect(grabberPlaylistTrackCount(12), 12);
    expect(grabberPlaylistTrackCount(7.0), 7);
  });

  test('non-map format entries are skipped', () {
    final formats = parseGrabberFormats([
      {'format_id': '18', 'resolution': '360p', 'ext': 'mp4', 'vcodec': 'avc1', 'acodec': 'mp4a'},
      'not-a-map',
      42,
      null,
      {'format_id': '22', 'resolution': 'unknown', 'ext': 'mp4', 'vcodec': 'avc1', 'acodec': 'mp4a'},
      {'format_id': '43', 'resolution': '360p', 'ext': 'mhtml', 'vcodec': 'avc1', 'acodec': 'mp4a'},
    ]);
    expect(formats.map((f) => f['format_id']).toList(), ['18']);
  });

  test('null raw formats parse as empty', () {
    expect(parseGrabberFormats(null), isEmpty);
  });

  test('two null-id formats both survive instead of collapsing to "null"', () {
    final sorted = sortGrabberFormats([
      {'format_id': null, 'resolution': '720p', 'ext': 'mp4', 'vcodec': 'avc1', 'acodec': 'none', 'filesize': 100},
      {'format_id': null, 'resolution': '360p', 'ext': 'mp4', 'vcodec': 'avc1', 'acodec': 'none', 'filesize': 200},
    ]);
    expect(sorted.length, 2);
    expect(sorted.map((f) => f['filesize']).toSet(), {100, 200});
  });

  test('duplicate real ids still dedup to the larger filesize', () {
    final sorted = sortGrabberFormats([
      {'format_id': '18', 'resolution': '360p', 'ext': 'mp4', 'vcodec': 'avc1', 'acodec': 'mp4a', 'filesize': 100},
      {'format_id': '18', 'resolution': '360p', 'ext': 'mp4', 'vcodec': 'avc1', 'acodec': 'mp4a', 'filesize': 300},
    ]);
    expect(sorted.length, 1);
    expect(sorted.first['filesize'], 300);
  });
}
