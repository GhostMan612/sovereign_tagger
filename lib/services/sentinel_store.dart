// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../core/sentinel_policy.dart';
import '../core/storage_client.dart';

class SentinelIssue {
  static const String nameMismatch = 'NAME_MISMATCH';
  static const String missingTitle = 'MISSING_TITLE';
  static const String missingArtist = 'MISSING_ARTIST';
  static const String missingAlbumArtist = 'MISSING_ALBUM_ARTIST';
  static const String missingAlbum = 'MISSING_ALBUM';
  static const String missingTrack = 'MISSING_TRACK';
  static const String missingYear = 'MISSING_YEAR';
  static const String missingGenre = 'MISSING_GENRE';
  static const String missingLyrics = 'MISSING_LYRICS';
  static const String missingArtwork = 'MISSING_ARTWORK';
  static const String artistAlbumArtistMismatch = 'ARTIST_ALBUM_ARTIST_MISMATCH';
  static const String nameCollision = 'NAME_COLLISION';
  static const String unreadableTags = 'UNREADABLE_TAGS';
  static const String featNotCanonical = 'FEAT_NOT_CANONICAL';
  static const String titleCaseDrift = 'TITLE_CASE_DRIFT';
}

class SentinelStatus {
  static const String open = 'open';
  static const String inForge = 'in_forge';
  static const String inPipeline = 'in_pipeline';
  static const String resolved = 'resolved';
  static const String ignored = 'ignored';
  static const String uncompletable = 'uncompletable';
  static const String stale = 'stale';
}

class SentinelUncompletableReason {
  static const String noCatalogMatch = 'NO_CATALOG_MATCH';
  static const String noLyricsSource = 'NO_LYRICS_SOURCE';
  static const String noArtworkSource = 'NO_ARTWORK_SOURCE';
}

class SentinelTagSnapshot {
  final String title;
  final String artist;
  final String albumArtist;
  final String album;
  final String track;
  final String year;
  final String genre;
  final String lyrics;
  final bool artwork;

  const SentinelTagSnapshot({
    this.title = '',
    this.artist = '',
    this.albumArtist = '',
    this.album = '',
    this.track = '',
    this.year = '',
    this.genre = '',
    this.lyrics = '',
    this.artwork = false,
  });

  bool get isComplete =>
      title.trim().isNotEmpty &&
      artist.trim().isNotEmpty &&
      albumArtist.trim().isNotEmpty &&
      album.trim().isNotEmpty &&
      track.trim().isNotEmpty &&
      year.trim().isNotEmpty &&
      genre.trim().isNotEmpty &&
      lyrics.trim().isNotEmpty &&
      artwork;

  Map<String, dynamic> toJson() => {
        'TITLE': title,
        'ARTIST': artist,
        'ALBUM_ARTIST': albumArtist,
        'ALBUM': album,
        'TRACK': track,
        'YEAR': year,
        'GENRE': genre,
        'LYRICS': lyrics,
        'ARTWORK': artwork,
      };

  factory SentinelTagSnapshot.fromJson(Map<String, dynamic> json) {
    for (final key in const ['TITLE', 'ARTIST', 'ALBUM_ARTIST', 'ALBUM', 'TRACK', 'YEAR', 'GENRE', 'LYRICS']) {
      final value = json[key];
      if (value != null && value is! String) {
        throw FormatException('Sentinel tag snapshot $key is not a string');
      }
    }
    final artwork = json['ARTWORK'];
    if (artwork != null && artwork is! bool) {
      throw const FormatException('Sentinel tag snapshot ARTWORK is not a bool');
    }
    return SentinelTagSnapshot(
      title: (json['TITLE'] as String?) ?? '',
      artist: (json['ARTIST'] as String?) ?? '',
      albumArtist: (json['ALBUM_ARTIST'] as String?) ?? '',
      album: (json['ALBUM'] as String?) ?? '',
      track: (json['TRACK'] as String?) ?? '',
      year: (json['YEAR'] as String?) ?? '',
      genre: (json['GENRE'] as String?) ?? '',
      lyrics: (json['LYRICS'] as String?) ?? '',
      artwork: artwork == true,
    );
  }
}

class SentinelHit {
  final String id;
  final String uri;
  final String path;
  final int size;
  final int dateAdded;
  final String displayName;
  final String expectedName;
  final List<String> issues;
  final String severity;
  final SentinelTagSnapshot tagSnapshot;
  final Map<String, dynamic> evidence;
  final String status;
  final String statusReason;
  final String firstSeen;
  final String lastSeen;
  final String scanId;

  const SentinelHit({
    required this.id,
    required this.uri,
    required this.path,
    required this.size,
    required this.dateAdded,
    required this.displayName,
    required this.expectedName,
    required this.issues,
    required this.severity,
    required this.tagSnapshot,
    this.evidence = const {},
    this.status = SentinelStatus.open,
    this.statusReason = '',
    required this.firstSeen,
    required this.lastSeen,
    required this.scanId,
  });

  SentinelHit copyWith({
    String? expectedName,
    List<String>? issues,
    String? severity,
    SentinelTagSnapshot? tagSnapshot,
    Map<String, dynamic>? evidence,
    String? status,
    String? statusReason,
    String? lastSeen,
    String? scanId,
  }) {
    return SentinelHit(
      id: id,
      uri: uri,
      path: path,
      size: size,
      dateAdded: dateAdded,
      displayName: displayName,
      expectedName: expectedName ?? this.expectedName,
      issues: issues ?? this.issues,
      severity: severity ?? this.severity,
      tagSnapshot: tagSnapshot ?? this.tagSnapshot,
      evidence: evidence ?? this.evidence,
      status: status ?? this.status,
      statusReason: statusReason ?? this.statusReason,
      firstSeen: firstSeen,
      lastSeen: lastSeen ?? this.lastSeen,
      scanId: scanId ?? this.scanId,
    );
  }

  static String fingerprintFor(String uri, int size, int dateAdded) =>
      SentinelStore._stableHash('$uri|$size|$dateAdded');

  String get fingerprint => fingerprintFor(uri, size, dateAdded);

  Map<String, dynamic> toJson() => {
        'id': id,
        'uri': uri,
        'path': path,
        'size': size,
        'dateAdded': dateAdded,
        'displayName': displayName,
        'expectedName': expectedName,
        'issues': issues,
        'severity': severity,
        'tagSnapshot': tagSnapshot.toJson(),
        'evidence': evidence,
        'status': status,
        'statusReason': statusReason,
        'firstSeen': firstSeen,
        'lastSeen': lastSeen,
        'scanId': scanId,
      };

  factory SentinelHit.fromJson(Map<String, dynamic> json) {
    for (final key in const ['id', 'uri', 'path', 'displayName', 'expectedName', 'severity', 'status', 'statusReason', 'firstSeen', 'lastSeen', 'scanId']) {
      final value = json[key];
      if (value != null && value is! String) {
        throw FormatException('Sentinel hit $key is not a string');
      }
    }
    final size = json['size'];
    if (size != null && size is! num) {
      throw const FormatException('Sentinel hit size is not a number');
    }
    final dateAdded = json['dateAdded'];
    if (dateAdded != null && dateAdded is! num) {
      throw const FormatException('Sentinel hit dateAdded is not a number');
    }
    final rawIssues = json['issues'];
    if (rawIssues != null && rawIssues is! List) {
      throw const FormatException('Sentinel hit issues is not a list');
    }
    final issues = <String>[];
    if (rawIssues is List) {
      for (final item in rawIssues) {
        if (item is! String) {
          throw const FormatException('Sentinel hit issue is not a string');
        }
        issues.add(item);
      }
    }
    final rawTag = json['tagSnapshot'];
    if (rawTag != null && rawTag is! Map) {
      throw const FormatException('Sentinel hit tagSnapshot is not an object');
    }
    final rawEvidence = json['evidence'];
    if (rawEvidence != null && rawEvidence is! Map) {
      throw const FormatException('Sentinel hit evidence is not an object');
    }
    return SentinelHit(
      id: (json['id'] as String?) ?? '',
      uri: (json['uri'] as String?) ?? '',
      path: (json['path'] as String?) ?? '',
      size: (size as num?)?.toInt() ?? 0,
      dateAdded: (dateAdded as num?)?.toInt() ?? 0,
      displayName: (json['displayName'] as String?) ?? '',
      expectedName: (json['expectedName'] as String?) ?? '',
      issues: issues,
      severity: (json['severity'] as String?) ?? 'medium',
      tagSnapshot: SentinelTagSnapshot.fromJson((rawTag as Map?)?.cast<String, dynamic>() ?? const {}),
      evidence: (rawEvidence as Map?)?.cast<String, dynamic>() ?? const {},
      status: (json['status'] as String?) ?? SentinelStatus.open,
      statusReason: (json['statusReason'] as String?) ?? '',
      firstSeen: (json['firstSeen'] as String?) ?? '',
      lastSeen: (json['lastSeen'] as String?) ?? '',
      scanId: (json['scanId'] as String?) ?? '',
    );
  }
}

class SentinelSummary {
  final int totalHits;
  final Map<String, int> byStatus;
  final Map<String, int> byIssue;
  final Map<String, int> bySeverity;
  final bool libraryChangedSinceScan;
  final String? lastScanId;
  final String? generatedAt;

  const SentinelSummary({
    required this.totalHits,
    required this.byStatus,
    required this.byIssue,
    this.bySeverity = const {},
    this.libraryChangedSinceScan = false,
    this.lastScanId,
    this.generatedAt,
  });

  int get openCount => byStatus[SentinelStatus.open] ?? 0;
}

class SentinelNamingPolicy {
  static Map<String, String> _tagsOf(SentinelTagSnapshot tags) {
    return <String, String>{
      'TITLE': tags.title,
      'ARTIST': tags.artist,
      'ALBUM_ARTIST': tags.albumArtist,
      'ALBUM': tags.album,
      'TRACK': tags.track,
      'YEAR': tags.year,
      'GENRE': tags.genre,
      'LYRICS': tags.lyrics,
      'ARTWORK': tags.artwork ? 'true' : 'false',
    };
  }

  static String formatExpectedFilename({required SentinelTagSnapshot tags, required String currentFilename}) {
    return SentinelPolicy.expectedFileName(_tagsOf(tags), displayName: currentFilename);
  }

  static List<String> evaluateIssues({required SentinelTagSnapshot tags, required String displayName}) {
    return SentinelPolicy.audit(_tagsOf(tags), displayName).issues;
  }
}

class SentinelScanProgress {
  final String scanId;
  final String startedAt;
  final int total;
  final int scanned;
  final int hits;
  final int sampled;
  final int sampleHits;
  final List<String> pendingUris;
  final List<String> sampledUris;

  const SentinelScanProgress({
    required this.scanId,
    required this.startedAt,
    required this.total,
    required this.scanned,
    required this.hits,
    required this.sampled,
    required this.sampleHits,
    required this.pendingUris,
    this.sampledUris = const [],
  });

  Map<String, dynamic> toJson() => {
        'scanId': scanId,
        'startedAt': startedAt,
        'total': total,
        'scanned': scanned,
        'hits': hits,
        'sampled': sampled,
        'sampleHits': sampleHits,
        'pendingUris': pendingUris,
        'sampledUris': sampledUris,
      };

  factory SentinelScanProgress.fromJson(Map<String, dynamic> json) {
    for (final key in const ['scanId', 'startedAt']) {
      final value = json[key];
      if (value != null && value is! String) {
        throw FormatException('Sentinel scan progress $key is not a string');
      }
    }
    for (final key in const ['total', 'scanned', 'hits', 'sampled', 'sampleHits']) {
      final value = json[key];
      if (value != null && value is! num) {
        throw FormatException('Sentinel scan progress $key is not a number');
      }
    }
    final pending = <String>[];
    final rawPending = json['pendingUris'];
    if (rawPending != null && rawPending is! List) {
      throw const FormatException('Sentinel scan progress pendingUris is not a list');
    }
    if (rawPending is List) {
      for (final item in rawPending) {
        if (item is! String) {
          throw const FormatException('Sentinel scan progress pendingUri is not a string');
        }
        pending.add(item);
      }
    }
    final sampled = <String>[];
    final rawSampled = json['sampledUris'];
    if (rawSampled != null && rawSampled is! List) {
      throw const FormatException('Sentinel scan progress sampledUris is not a list');
    }
    if (rawSampled is List) {
      for (final item in rawSampled) {
        if (item is! String) {
          throw const FormatException('Sentinel scan progress sampledUri is not a string');
        }
        sampled.add(item);
      }
    }
    return SentinelScanProgress(
      scanId: (json['scanId'] as String?) ?? '',
      startedAt: (json['startedAt'] as String?) ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
      scanned: (json['scanned'] as num?)?.toInt() ?? 0,
      hits: (json['hits'] as num?)?.toInt() ?? 0,
      sampled: (json['sampled'] as num?)?.toInt() ?? 0,
      sampleHits: (json['sampleHits'] as num?)?.toInt() ?? 0,
      pendingUris: pending,
      sampledUris: sampled,
    );
  }
}

class SentinelStore extends ChangeNotifier {
  SentinelStore._();
  static final SentinelStore instance = SentinelStore._();

  static const int schemaVersion = 1;
  static const String fileName = 'sentinel_hits.json';
  static const String progressFileName = 'sentinel_progress.json';
  static bool Function()? isHeavyOperationActive;
  static void Function(SentinelHit hit)? onOpenInForge;
  static Future<void> Function(List<SentinelHit> hits)? onSendToPipeline;

  final Map<String, SentinelHit> _hitsById = <String, SentinelHit>{};
  String? _lastScanId;
  String? _generatedAt;
  int _lastScanLibraryRevision = -1;
  SentinelScanProgress? _scanProgress;
  Future<void>? _loadFuture;
  Future<void> _pendingSave = Future<void>.value();
  bool _loadedOk = false;
  List<SentinelHit> get allHits => List.unmodifiable(_hitsById.values);
  SentinelScanProgress? get scanProgress => _scanProgress;

  bool get libraryChangedSinceScan =>
      _lastScanLibraryRevision >= 0 && _lastScanLibraryRevision != StorageClient.libraryRevision.value;

  Future<File> _resolveStoreFile() async {
    final directory = await getApplicationDocumentsDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}/$fileName');
  }

  Future<File> _resolveProgressFile() async {
    final directory = await getApplicationDocumentsDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}/$progressFileName');
  }

  static Map<String, dynamic> migratePayload(Map<String, dynamic> decoded) {
    final rawVersion = decoded['schemaVersion'];
    final fromVersion = rawVersion == null
        ? 0
        : rawVersion is int
            ? rawVersion
            : throw const FormatException('Sentinel store schemaVersion is not an integer');
    if (fromVersion > schemaVersion) {
      throw const FormatException('Unsupported Sentinel store schema');
    }
    if (fromVersion < 1) {
      return <String, dynamic>{...decoded, 'schemaVersion': 1};
    }
    return decoded;
  }

  static List<SentinelHit> parseHits(Object? rawHits) {
    if (rawHits is! List) {
      throw const FormatException('Sentinel store hits are missing');
    }
    final parsed = <SentinelHit>[];
    for (final entry in rawHits) {
      if (entry is! Map) {
        throw const FormatException('Sentinel store hit is not an object');
      }
      parsed.add(SentinelHit.fromJson(entry.cast<String, dynamic>()));
    }
    return parsed;
  }

  Future<void> ensureLoaded() => _loadFuture ??= _load();

  void _requireLoaded() {
    if (!_loadedOk) {
      throw StateError('SentinelStore: refusing to write before a successful load');
    }
  }

  @visibleForTesting
  void resetForTest() {
    _loadFuture = null;
    _loadedOk = false;
    _hitsById.clear();
    _lastScanId = null;
    _generatedAt = null;
    _lastScanLibraryRevision = -1;
    _scanProgress = null;
    _pendingSave = Future<void>.value();
  }

  Future<void> _load() async {
    try {
      final file = await _resolveStoreFile();
      if (!await file.exists()) {
        _loadedOk = true;
        return;
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Sentinel store is not an object');
      }
      final migrated = migratePayload(decoded);
      final loadedHits = parseHits(migrated['hits']);
      _hitsById
        ..clear()
        ..addEntries(loadedHits.map((hit) => MapEntry(hit.id, hit)));
      _lastScanId = migrated['scanId']?.toString();
      _generatedAt = migrated['generatedAt']?.toString();
      _scanProgress = null;
      final rawProgress = migrated['progress'];
      if (rawProgress is Map) {
        _scanProgress = SentinelScanProgress.fromJson(rawProgress.cast<String, dynamic>());
      }
      await _loadProgressDelta();
      _loadedOk = true;
      notifyListeners();
    } catch (error, stackTrace) {
      _loadFuture = null;
      _loadedOk = false;
      debugPrint('SENTINEL: Failed to load $fileName: $error');
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _loadProgressDelta() async {
    final file = await _resolveProgressFile();
    if (!await file.exists()) return;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Sentinel progress delta is not an object');
      }
      _scanProgress = SentinelScanProgress.fromJson(decoded);
    } catch (error) {
      debugPrint('SENTINEL: Ignoring corrupt $progressFileName: $error');
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  Future<void> _writeProgressDelta() async {
    final progress = _scanProgress;
    if (progress == null) return;
    final file = await _resolveProgressFile();
    final partFile = File('${file.path}.part');
    await partFile.writeAsString(jsonEncode(progress.toJson()), flush: true);
    await partFile.rename(file.path);
  }

  Future<void> restoreSnapshotJson(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Sentinel backup is not an object');
    }
    final migrated = migratePayload(decoded);
    final restored = parseHits(migrated['hits']);
    _hitsById
      ..clear()
      ..addEntries(restored.map((hit) => MapEntry(hit.id, hit)));
    _lastScanId = migrated['scanId']?.toString();
    _generatedAt = migrated['generatedAt']?.toString();
    final rawProgress = migrated['progress'];
    _scanProgress = rawProgress is Map
        ? SentinelScanProgress.fromJson(rawProgress.cast<String, dynamic>())
        : null;
    _loadedOk = true;
    _loadFuture = Future<void>.value();
    await saveAtomically();
    final progressFile = await _resolveProgressFile();
    if (await progressFile.exists()) {
      await progressFile.delete();
    }
    notifyListeners();
  }

  Future<void> saveAtomically() {
    _requireLoaded();
    final next = _pendingSave.then((_) => _writeSnapshot());
    _pendingSave = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('SENTINEL: Atomic save failed: $error');
      },
    );
    return next;
  }

  Map<String, dynamic> _snapshotPayload(List<SentinelHit> hits) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'scanId': _lastScanId ?? nowIso,
      'generatedAt': _generatedAt ?? nowIso,
      'hits': hits.map((hit) => hit.toJson()).toList(),
      'progress': _scanProgress?.toJson(),
    };
  }

  String exportHitsJson(List<SentinelHit> hits) {
    return const JsonEncoder.withIndent('  ').convert(_snapshotPayload(hits));
  }

  String exportHitsCsv(List<SentinelHit> hits) {
    final buffer = StringBuffer('status,severity,issues,displayName,expectedName,path\n');
    for (final hit in hits) {
      buffer.writeln([
        _csvCell(hit.status),
        _csvCell(hit.severity),
        _csvCell(hit.issues.join('; ')),
        _csvCell(hit.displayName),
        _csvCell(hit.expectedName),
        _csvCell(hit.path),
      ].join(','));
    }
    return buffer.toString();
  }

  static String _csvCell(String value) {
    final stripped = value.trimLeft();
    final safe = stripped.startsWith('=') ||
            stripped.startsWith('+') ||
            stripped.startsWith('-') ||
            stripped.startsWith('@') ||
            stripped.startsWith('|') ||
            stripped.startsWith('%')
        ? "'$value"
        : value;
    if (safe.contains(',') || safe.contains('"') || safe.contains('\n') || safe.contains('\r')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  Future<void> _writeSnapshot() async {
    final file = await _resolveStoreFile();
    final partFile = File('${file.path}.part');
    await partFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(_snapshotPayload(allHits)),
      flush: true,
    );
    await partFile.rename(file.path);
  }

  Future<SentinelSummary> sentinelSummary() async {
    await ensureLoaded();
    final byStatus = <String, int>{};
    final byIssue = <String, int>{};
    final bySeverity = <String, int>{};
    for (final h in _hitsById.values) {
      byStatus[h.status] = (byStatus[h.status] ?? 0) + 1;
      if (h.status == SentinelStatus.open) {
        bySeverity[h.severity] = (bySeverity[h.severity] ?? 0) + 1;
        for (final issue in h.issues) {
          byIssue[issue] = (byIssue[issue] ?? 0) + 1;
        }
      }
    }
    return SentinelSummary(
      totalHits: _hitsById.length,
      byStatus: byStatus,
      byIssue: byIssue,
      bySeverity: bySeverity,
      libraryChangedSinceScan: libraryChangedSinceScan,
      lastScanId: _lastScanId,
      generatedAt: _generatedAt,
    );
  }

  Future<List<SentinelHit>> sentinelHits({String? issue, String? severity, String? status = SentinelStatus.open, int limit = 10}) async {
    await ensureLoaded();
    final filtered = _hitsById.values.where((h) {
      if (status != null && status.isNotEmpty && h.status != status) return false;
      if (severity != null && severity.isNotEmpty && h.severity != severity) return false;
      if (issue != null && issue.isNotEmpty && !h.issues.contains(issue)) return false;
      return true;
    }).toList();
    return (limit > 0 && filtered.length > limit) ? filtered.sublist(0, limit) : filtered;
  }

  Future<SentinelHit?> sentinelHit(String id) async {
    await ensureLoaded();
    return _hitsById[id];
  }

  SentinelHit? byId(String id) => _hitsById[id];

  SentinelHit? byUri(String uri) {
    for (final h in _hitsById.values) {
      if (h.uri == uri) return h;
    }
    return null;
  }

  Future<void> upsertAll(List<SentinelHit> incoming) async {
    await ensureLoaded();
    for (final hit in incoming) {
      _hitsById[hit.id] = hit;
    }
    await saveAtomically();
    notifyListeners();
  }

  Future<void> removeAll(List<String> ids) async {
    await ensureLoaded();
    final before = _hitsById.length;
    for (final id in ids) {
      _hitsById.remove(id);
    }
    if (_hitsById.length != before) {
      await saveAtomically();
      notifyListeners();
    }
  }

  Future<bool> setStatus(String hitId, String status, String reason) =>
      _transitionStatus(hitId, status: status, reason: reason);

  Future<void> markStaleForMissing(Set<String> seenUris) async {
    await ensureLoaded();
    var changed = false;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    for (final entry in _hitsById.entries.toList()) {
      final hit = entry.value;
      if (hit.status == SentinelStatus.stale) continue;
      if (hit.uri.isEmpty || seenUris.contains(hit.uri)) continue;
      _hitsById[entry.key] = hit.copyWith(status: SentinelStatus.stale, statusReason: 'File no longer in MediaStore', lastSeen: nowIso);
      changed = true;
    }
    if (changed) {
      await saveAtomically();
      notifyListeners();
    }
  }

  Future<void> pruneStale() async {
    await ensureLoaded();
    final before = _hitsById.length;
    _hitsById.removeWhere((_, h) => h.status == SentinelStatus.stale);
    if (_hitsById.length != before) {
      await saveAtomically();
      notifyListeners();
    }
  }

  Future<void> setScanMetadata(String scanId, String generatedAt) async {
    _requireLoaded();
    _lastScanId = scanId;
    _generatedAt = generatedAt;
    _lastScanLibraryRevision = StorageClient.libraryRevision.value;
    await saveAtomically();
    notifyListeners();
  }

  Future<void> saveScanProgress(SentinelScanProgress value) async {
    _requireLoaded();
    _scanProgress = value;
    await _writeProgressDelta();
  }

  void notifyScanStateChanged() => notifyListeners();

  Future<void> clearScanProgress() async {
    _requireLoaded();
    final progressFile = await _resolveProgressFile();
    if (await progressFile.exists()) {
      await progressFile.delete();
    }
    if (_scanProgress == null) return;
    _scanProgress = null;
    await saveAtomically();
    notifyListeners();
  }

  Future<bool> sentinelOpenInForge(String hitId) async {
    await ensureLoaded();
    final hit = _hitsById[hitId];
    if (hit == null || hit.path.isEmpty) return false;
    final handler = onOpenInForge;
    if (handler == null) return false;
    handler(hit);
    _hitsById[hitId] = hit.copyWith(status: SentinelStatus.inForge, lastSeen: DateTime.now().toUtc().toIso8601String());
    await saveAtomically();
    notifyListeners();
    return true;
  }

  Future<int> sentinelSendToPipeline(List<String> hitIds) async {
    await ensureLoaded();
    final handler = onSendToPipeline;
    if (handler == null) return 0;
    final selected = <SentinelHit>[];
    for (final id in hitIds) {
      final hit = _hitsById[id];
      if (hit != null) selected.add(hit);
    }
    if (selected.isEmpty) return 0;
    await handler(List<SentinelHit>.unmodifiable(selected));
    var count = 0;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    for (final id in hitIds) {
      final hit = _hitsById[id];
      if (hit == null) continue;
      _hitsById[id] = hit.copyWith(
        status: SentinelStatus.inPipeline,
        statusReason: 'Sent to Pipeline',
        evidence: <String, dynamic>{...hit.evidence, 'sentinelHandoff': 'pipeline', 'sentinelHandoffAt': nowIso},
        lastSeen: nowIso,
      );
      count++;
    }
    if (count > 0) {
      await saveAtomically();
      notifyListeners();
    }
    return count;
  }

  Future<bool> sentinelMarkUncompletable(String hitId, String reason) =>
      _transitionStatus(hitId, status: SentinelStatus.uncompletable, reason: reason.trim().isEmpty ? SentinelUncompletableReason.noCatalogMatch : reason.trim());

  Future<bool> sentinelIgnore(String hitId, String reason) =>
      _transitionStatus(hitId, status: SentinelStatus.ignored, reason: reason.trim().isEmpty ? 'OPERATOR_IGNORED' : reason.trim());

  Future<bool> recordGhostAction(String hitId, {required String action, required String source, required String reason}) async {
    await ensureLoaded();
    final hit = _hitsById[hitId];
    if (hit == null) return false;
    final trail = <Map<String, dynamic>>[];
    final existing = hit.evidence['ghost'];
    if (existing is List) {
      for (final entry in existing) {
        if (entry is Map) trail.add(Map<String, dynamic>.from(entry));
      }
    }
    trail.add(<String, dynamic>{
      'action': action,
      'source': source,
      'at': DateTime.now().toUtc().toIso8601String(),
      'reason': reason,
    });
    _hitsById[hitId] = hit.copyWith(evidence: <String, dynamic>{...hit.evidence, 'ghost': trail});
    await saveAtomically();
    notifyListeners();
    return true;
  }

  Future<bool> _transitionStatus(String hitId, {required String status, required String reason}) async {
    await ensureLoaded();
    final hit = _hitsById[hitId];
    if (hit == null) return false;
    _hitsById[hitId] = hit.copyWith(status: status, statusReason: reason, lastSeen: DateTime.now().toUtc().toIso8601String());
    await saveAtomically();
    notifyListeners();
    return true;
  }

  static String _stableHash(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return 'hit_${hash.toRadixString(16).padLeft(8, '0')}';
  }
}
