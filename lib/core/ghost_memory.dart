// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ghost_commands.dart';

class GhostPlayRecord {
  final String path;
  final String title;
  final String artist;
  final int playedAtMs;

  const GhostPlayRecord({
    required this.path,
    required this.title,
    required this.artist,
    required this.playedAtMs,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'title': title,
        'artist': artist,
        'playedAtMs': playedAtMs,
      };

  factory GhostPlayRecord.fromJson(Map<String, dynamic> json) {
    for (final key in const ['path', 'title', 'artist']) {
      final value = json[key];
      if (value != null && value is! String) {
        throw FormatException('Ghost play record $key is not a string');
      }
    }
    final playedAtMs = json['playedAtMs'];
    if (playedAtMs != null && playedAtMs is! num) {
      throw const FormatException('Ghost play record playedAtMs is not a number');
    }
    return GhostPlayRecord(
      path: (json['path'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      artist: (json['artist'] as String?) ?? '',
      playedAtMs: (playedAtMs as num?)?.toInt() ?? 0,
    );
  }
}

class GhostMemory {
  static const String _blobKey = 'ghost_memory_blob_v1';
  static const String _playHistoryKey = 'ghost_memory_play_history_v1';
  static const String _artistCountsKey = 'ghost_memory_artist_counts_v1';
  static const String _nameFixesKey = 'ghost_memory_name_fixes_v1';
  static const String _lastSentinelSummaryKey = 'ghost_memory_last_sentinel_v1';
  static const int schemaVersion = 1;
  static const int _maxHistory = 120;

  static final List<GhostPlayRecord> _history = <GhostPlayRecord>[];
  static final Map<String, int> _artistCounts = <String, int>{};
  static final Map<String, String> _nameFixes = <String, String>{};
  static String _lastSentinelSummary = '';
  static Future<void>? _loadFuture;
  static Future<void> _mutationQueue = Future<void>.value();
  static int _revision = 0;
  static int get revision => _revision;
  static int _forgetting = 0;
  static bool get isForgetting => _forgetting > 0;

  static List<GhostPlayRecord> get history => List.unmodifiable(_history);
  static Map<String, int> get artistCounts => Map.unmodifiable(_artistCounts);
  static String get lastSentinelSummary => _lastSentinelSummary;

  static Future<void> ensureLoaded() => _loadFuture ??= _load();

  @visibleForTesting
  static void resetForTest() {
    _loadFuture = null;
    _history.clear();
    _artistCounts.clear();
    _nameFixes.clear();
    _lastSentinelSummary = '';
    _revision = 0;
    _forgetting = 0;
  }

  static Map<String, dynamic> migrateBlob(Map<String, dynamic> decoded) {
    final rawVersion = decoded['schemaVersion'];
    final fromVersion = rawVersion == null
        ? 0
        : rawVersion is int
            ? rawVersion
            : throw const FormatException('Ghost memory schemaVersion is not an integer');
    if (fromVersion > schemaVersion) {
      throw const FormatException('Unsupported Ghost memory schema');
    }
    if (fromVersion < 1) {
      return <String, dynamic>{...decoded, 'schemaVersion': 1};
    }
    return decoded;
  }

  static Future<String?> exportBlob() async {
    await ensureLoaded();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_blobKey);
  }

  static Future<void> importBlob(String blob) async {
    final decoded = jsonDecode(blob);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Ghost memory backup is not an object');
    }
    migrateBlob(decoded);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_blobKey, blob)) {
      throw StateError('GhostMemory restore failed');
    }
    _loadFuture = null;
    await ensureLoaded();
  }

  static Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final loadedHistory = <GhostPlayRecord>[];
      final loadedCounts = <String, int>{};
      final loadedNameFixes = <String, String>{};
      var loadedSummary = '';
      final rawBlob = prefs.getString(_blobKey);
      if (rawBlob != null && rawBlob.isNotEmpty) {
        final decoded = jsonDecode(rawBlob);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Invalid Ghost memory blob');
        }
        final migrated = migrateBlob(decoded);
        final rawHistory = migrated['history'];
        if (rawHistory is List) {
          for (final record in rawHistory) {
            if (record is! Map) {
              throw const FormatException('Ghost memory history entry is not an object');
            }
            loadedHistory.add(GhostPlayRecord.fromJson(record.cast<String, dynamic>()));
          }
        }
        final rawCounts = migrated['artistCounts'];
        if (rawCounts is Map) {
          rawCounts.forEach((key, value) {
            if (value is! num) {
              throw const FormatException('Ghost memory artist count is not a number');
            }
            loadedCounts[key.toString()] = value.toInt();
          });
        }
        final rawFixes = migrated['nameFixes'];
        if (rawFixes is Map) {
          rawFixes.forEach((key, value) {
            if (value is! String) {
              throw const FormatException('Ghost memory name fix is not a string');
            }
            loadedNameFixes[key.toString()] = value;
          });
        }
        final rawSummary = migrated['lastSentinelSummary'];
        if (rawSummary != null && rawSummary is! String) {
          throw const FormatException('Ghost memory lastSentinelSummary is not a string');
        }
        loadedSummary = (rawSummary as String?) ?? '';
      } else {
        final rawHistory = prefs.getString(_playHistoryKey);
        if (rawHistory != null && rawHistory.isNotEmpty) {
          final decoded = jsonDecode(rawHistory);
          if (decoded is! List) {
            throw const FormatException('Invalid Ghost play history');
          }
          for (final record in decoded) {
            if (record is! Map) {
              throw const FormatException('Ghost memory history entry is not an object');
            }
            loadedHistory.add(GhostPlayRecord.fromJson(record.cast<String, dynamic>()));
          }
        }
        final rawCounts = prefs.getString(_artistCountsKey);
        if (rawCounts != null && rawCounts.isNotEmpty) {
          final decoded = jsonDecode(rawCounts);
          if (decoded is! Map) {
            throw const FormatException('Invalid Ghost artist counts');
          }
          decoded.forEach((key, value) {
            if (value is! num) {
              throw const FormatException('Ghost memory artist count is not a number');
            }
            loadedCounts[key.toString()] = value.toInt();
          });
        }
        final rawFixes = prefs.getString(_nameFixesKey);
        if (rawFixes != null && rawFixes.isNotEmpty) {
          final decoded = jsonDecode(rawFixes);
          if (decoded is! Map) {
            throw const FormatException('Invalid Ghost name corrections');
          }
          decoded.forEach((key, value) {
            if (value is! String) {
              throw const FormatException('Ghost memory name fix is not a string');
            }
            loadedNameFixes[key.toString()] = value;
          });
        }
        loadedSummary = prefs.getString(_lastSentinelSummaryKey) ?? '';
      }
      _history
        ..clear()
        ..addAll(loadedHistory.take(_maxHistory));
      _artistCounts
        ..clear()
        ..addAll(loadedCounts);
      _nameFixes
        ..clear()
        ..addAll(loadedNameFixes);
      _lastSentinelSummary = loadedSummary;
    } catch (error, stackTrace) {
      _loadFuture = null;
      debugPrint('GHOST_MEMORY: load failed: $error');
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  static Future<void> _enqueue(Future<void> Function() operation) {
    final next = _mutationQueue.then((_) => operation());
    _mutationQueue = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('GHOST_MEMORY: mutation failed: $error');
      },
    );
    return next;
  }

  static Future<void> recordPlay({
    required String path,
    required String title,
    required String artist,
  }) => _enqueue(() async {
    await ensureLoaded();
    _history.insert(
      0,
      GhostPlayRecord(
        path: path,
        title: title,
        artist: artist,
        playedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (_history.length > _maxHistory) {
      _history.removeRange(_maxHistory, _history.length);
    }
    final normalizedArtist = artist.trim();
    if (normalizedArtist.isNotEmpty &&
        normalizedArtist.toLowerCase() != 'unknown artist') {
      _artistCounts[normalizedArtist] =
          (_artistCounts[normalizedArtist] ?? 0) + 1;
    }
    await _persist();
  });

  static Future<void> recordSentinelSummary(String summary, {bool Function()? isCurrent}) =>
      _enqueue(() async {
    await ensureLoaded();
    if (isCurrent != null && !isCurrent()) return;
    if (isCurrent != null && !isCurrent()) return;
    _lastSentinelSummary = summary;
    await _persist();
  });

  static Future<bool> claimSentinelSummary(String summary, {required bool Function() isCurrent}) async {
    var claimed = false;
    await _enqueue(() async {
      await ensureLoaded();
      if (!isCurrent() || _lastSentinelSummary.split('|').first == summary.split('|').first) return;
      _lastSentinelSummary = summary;
      await _persist();
      claimed = true;
    });
    return claimed;
  }

  static Future<List<String>> topArtists({int limit = 5}) async {
    await ensureLoaded();
    if (limit <= 0) return const [];
    final entries = _artistCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).map((entry) => entry.key).toList();
  }

  static Future<void> forgetAll() {
    _forgetting++;
    _revision++;
    GhostCommandBus.clearForgeFollowUp();
    return _enqueue(() async {
    try {
      await ensureLoaded();
    } catch (error) {
      debugPrint('GHOST_MEMORY: proceeding with reset after load error: $error');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_blobKey);
    await prefs.remove(_playHistoryKey);
    await prefs.remove(_artistCountsKey);
    await prefs.remove(_nameFixesKey);
    await prefs.remove(_lastSentinelSummaryKey);
    _history.clear();
    _artistCounts.clear();
    _nameFixes.clear();
    _lastSentinelSummary = '';
    _loadFuture = Future<void>.value();
    }).whenComplete(() => _forgetting--);
  }

  static Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final blob = jsonEncode(<String, dynamic>{
      'schemaVersion': schemaVersion,
      'history': _history.map((record) => record.toJson()).toList(),
      'artistCounts': _artistCounts,
      'nameFixes': _nameFixes,
      'lastSentinelSummary': _lastSentinelSummary,
    });
    if (!await prefs.setString(_blobKey, blob)) {
      throw StateError('GhostMemory persist failed');
    }
  }
}
