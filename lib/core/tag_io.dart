// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'title_cleaner.dart';

class TagIO {
  static const MethodChannel _channel = MethodChannel('com.sovereign.tagger/id3');

  static const Set<String> writableExtensions = {'mp3', 'm4a', 'm4b', 'mp4', 'flac', 'ogg', 'wav', 'aif', 'aiff', 'wma', 'dsf'};

  static const List<String> editableKeys = [
    'TITLE', 'ARTIST', 'ALBUM', 'ALBUM_ARTIST', 'YEAR', 'GENRE', 'TRACK', 'TRACK_TOTAL', 'DISC_NO', 'DISC_TOTAL',
    'COMPOSER', 'PRODUCER', 'COMMENT', 'LANGUAGE', 'ENCODER', 'LYRICS', 'ARTWORK_BASE64',
  ];

  /// Key carrying the ID3v2 major version ('3' or '4') in [read] results;
  /// '' when the file has no ID3v2 tag. See Id3Tagger.id3v2VersionOf
  /// (Kid3 P2 version preservation).
  static const String id3v2VersionKey = 'ID3V2_VERSION';

  /// Sets the ID3v2 version written for new/empty tags (3 or 4). Existing
  /// tags keep their version (Kid3 P2 preservation). Proposed default is 3
  /// (v2.3); the default version is Glenn's call.
  static Future<void> setDefaultId3v2Version(int version) async {
    if (version != 3 && version != 4) {
      throw ArgumentError.value(
          version, 'version', 'ID3v2 default version must be 3 or 4');
    }
    await _channel.invokeMethod(
        'setDefaultId3v2Version', {'version': version});
  }

  static const Set<String> _numericKeys = {'TRACK', 'TRACK_TOTAL', 'DISC_NO', 'DISC_TOTAL'};

  static bool canWrite(String path) => writableExtensions.contains(TitleCleaner.extensionOf(path));

  static Future<Map<String, String>> read(String path, {bool withArtwork = true}) async {
    try {
      final Map<Object?, Object?>? raw = await _channel.invokeMethod('readTags', {'filePath': path, 'skipArtwork': !withArtwork});
      if (raw == null) return {};
      return raw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
    } catch (e) {
      debugPrint('TAGIO: readTags failed for $path: $e');
      return {};
    }
  }

  static Future<bool> write(String path, Map<String, String> metadata) async {
    return _writeOnce(path, metadata);
  }

  static Future<bool> _writeOnce(String path, Map<String, String> metadata) async {
    try {
      final ok = await _channel.invokeMethod('writeTags', {'filePath': path, 'metadata': metadata});
      if (ok != true) debugPrint('TAGIO: writeTags refused $path (jaudiotagger rejected the container)');
      return ok == true;
    } catch (e) {
      debugPrint('TAGIO: writeTags threw for $path: $e');
      return false;
    }
  }

  static String _normalized(String key, String value) {
    final v = value.trim();
    if (_numericKeys.contains(key)) {
      final n = int.tryParse(v.split('/').first.trim());
      return n == null ? v : n.toString();
    }
    if (key == 'YEAR') return v.length >= 4 ? v.substring(0, 4) : v;
    return v;
  }

  static List<String> verify(Map<String, String> wanted, Map<String, String> back) {
    final mismatches = <String>[];
    for (final key in editableKeys) {
      if (key == 'ARTWORK_BASE64') continue;
      if (!wanted.containsKey(key)) continue;
      if (_normalized(key, wanted[key] ?? '') != _normalized(key, back[key] ?? '')) mismatches.add(key);
    }
    if ((wanted['ARTWORK_BASE64'] ?? '').isNotEmpty && (back['ARTWORK_BASE64'] ?? '').isEmpty) mismatches.add('ARTWORK');
    if ((wanted['LYRICS'] ?? '').trim().isNotEmpty && (back['LYRICS'] ?? '').trim().isEmpty) mismatches.add('LYRICS');
    return mismatches;
  }
}