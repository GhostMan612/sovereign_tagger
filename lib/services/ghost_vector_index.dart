// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../core/embedding_model.dart';
import '../core/embedding_service.dart';
import '../core/tag_io.dart';
import 'ghost_brain.dart';

class GhostSemanticMatch {
  final GhostTrack track;
  final double score;
  final String snippet;

  const GhostSemanticMatch({
    required this.track,
    required this.score,
    required this.snippet,
  });
}

class GhostVectorIndexState {
  final int indexedCount;
  final int totalCount;
  final int engineId;
  final bool isIndexing;
  final double progress;
  final String statusText;

  const GhostVectorIndexState({
    this.indexedCount = 0,
    this.totalCount = 0,
    this.engineId = EmbeddingGemmaService.fallbackEngineId,
    this.isIndexing = false,
    this.progress = 0.0,
    this.statusText = 'Vector index idle.',
  });

  GhostVectorIndexState copyWith({
    int? indexedCount,
    int? totalCount,
    int? engineId,
    bool? isIndexing,
    double? progress,
    String? statusText,
  }) {
    return GhostVectorIndexState(
      indexedCount: indexedCount ?? this.indexedCount,
      totalCount: totalCount ?? this.totalCount,
      engineId: engineId ?? this.engineId,
      isIndexing: isIndexing ?? this.isIndexing,
      progress: progress ?? this.progress,
      statusText: statusText ?? this.statusText,
    );
  }
}

class _VectorRecord {
  final String path;
  final int modifiedMs;
  final int snippetHash;
  final String snippet;
  final Float32List vector;

  const _VectorRecord({
    required this.path,
    required this.modifiedMs,
    required this.snippetHash,
    required this.snippet,
    required this.vector,
  });
}

class GhostVectorIndex {
  GhostVectorIndex._()
      : _embedder = EmbeddingGemmaService.instance,
        _indexFileOverride = null;

  GhostVectorIndex.scoped({
    EmbeddingGemmaService? embedder,
    required Future<File> Function() indexFile,
  })  : _embedder = embedder ?? EmbeddingGemmaService.instance,
        _indexFileOverride = indexFile;

  static final GhostVectorIndex instance = GhostVectorIndex._();

  static const int _magic = 0x47564543;
  static const int _formatVersion = 1;
  static const String _fileName = 'ghost_vectors.bin';

  static final RegExp _lrcTimeTag = RegExp(r'\[\d{1,3}:\d{2}(?:[.:]\d{1,3})?\]');
  static final RegExp _lrcMetaTag = RegExp(r'^\[[a-zA-Z]+:.*\]$');

  final ValueNotifier<GhostVectorIndexState> state =
      ValueNotifier<GhostVectorIndexState>(const GhostVectorIndexState());

  final Map<String, _VectorRecord> _records = <String, _VectorRecord>{};
  final Map<String, String> _indexedMetadata = <String, String>{};
  final EmbeddingGemmaService _embedder;
  final Future<File> Function()? _indexFileOverride;
  Map<String, String>? _warmLibrary;
  Future<int>? _preparation;
  Future<void>? _diskLoading;
  int _preparedEngineEpoch = -1;
  int _revision = 0;
  int _loadedEngineId = 0;
  bool _diskLoaded = false;
  bool _cancelRequested = false;

  bool get isWarm =>
      _diskLoaded &&
      _preparation == null &&
      !state.value.isIndexing &&
      _records.isNotEmpty &&
      _warmLibrary?.length == _records.length &&
      _embedder.isReadyForWarmSearch &&
      _loadedEngineId == _embedder.activeEngineId &&
      _preparedEngineEpoch == _embedder.engineEpoch;

  bool isWarmFor(List<GhostTrack> library) {
    if (!isWarm || library.isEmpty || library.length != _warmLibrary!.length) {
      return false;
    }
    final seen = <String>{};
    for (final track in library) {
      if (!seen.add(track.path) ||
          _warmLibrary![track.path] != _trackSignature(track) ||
          !_records.containsKey(track.path)) {
        return false;
      }
    }
    return true;
  }

  static String _trackSignature(GhostTrack track) => jsonEncode([
        track.title,
        track.artist,
        track.album,
        track.trackNo,
        track.discNo,
        track.dateAdded,
      ]);

  Future<File> _indexFile() async {
    final override = _indexFileOverride;
    if (override != null) return override();
    final dir = await EmbeddingModel.directory();
    return File('${dir.path}/$_fileName');
  }

  Future<void> clearIndex() async {
    final f = await _indexFile();
    if (f.existsSync()) await f.delete();
    _records.clear();
    _indexedMetadata.clear();
    _warmLibrary = null;
    _diskLoaded = false;
    _diskLoading = null;
    _loadedEngineId = 0;
    _revision++;
    state.value = const GhostVectorIndexState();
  }

  void cancelIndexing() {
    _cancelRequested = true;
    _warmLibrary = null;
    _revision++;
  }

  Future<void> loadFromDiskIfNeeded() async {
    if (_diskLoaded) return;
    final loading = _diskLoading;
    if (loading != null) return loading;
    final future = _loadFromDisk();
    _diskLoading = future;
    try {
      await future;
    } finally {
      _diskLoading = null;
    }
  }

  static void validateIndexBytes(Uint8List bytes) {
    if (bytes.length < 20) {
      throw const FormatException('ghost_vectors.bin truncated header');
    }
    final bd = ByteData.sublistView(bytes);
    final dims = bd.getUint32(12, Endian.little);
    final count = bd.getUint32(16, Endian.little);
    var offset = 20;
    for (var i = 0; i < count; i++) {
      if (offset + 2 > bytes.length) {
        throw FormatException('ghost_vectors.bin truncated record $i path length');
      }
      final pathLen = bd.getUint16(offset, Endian.little);
      offset += 2;
      if (offset + pathLen + 2 > bytes.length) {
        throw FormatException('ghost_vectors.bin truncated record $i path');
      }
      offset += pathLen;
      final snipLen = bd.getUint16(offset, Endian.little);
      offset += 2;
      if (offset + snipLen + 12 + dims * 4 > bytes.length) {
        throw FormatException('ghost_vectors.bin truncated record $i vector');
      }
      offset += snipLen + 12 + dims * 4;
    }
    if (offset != bytes.length) {
      throw const FormatException('ghost_vectors.bin trailing bytes');
    }
  }

  Future<void> _loadFromDisk() async {
    _warmLibrary = null;
    _revision++;
    try {
      final f = await _indexFile();
      if (!f.existsSync()) {
        _diskLoaded = true;
        return;
      }
      final bytes = await f.readAsBytes();
      if (bytes.isEmpty) {
        _diskLoaded = true;
        return;
      }
      if (bytes.length < 20) {
        throw const FormatException('ghost_vectors.bin truncated header');
      }
      final bd = ByteData.sublistView(bytes);
      final magic = bd.getUint32(0, Endian.little);
      final ver = bd.getUint32(4, Endian.little);
      final engId = bd.getUint32(8, Endian.little);
      final dims = bd.getUint32(12, Endian.little);
      final count = bd.getUint32(16, Endian.little);
      if (magic != _magic || ver != _formatVersion || dims != EmbeddingGemmaService.dims) {
        _diskLoaded = true;
        return;
      }
      validateIndexBytes(bytes);

      var offset = 20;
      final loaded = <String, _VectorRecord>{};
      for (var i = 0; i < count; i++) {
        final pathLen = bd.getUint16(offset, Endian.little);
        offset += 2;
        final path = utf8.decode(bytes.sublist(offset, offset + pathLen), allowMalformed: true);
        offset += pathLen;
        final snipLen = bd.getUint16(offset, Endian.little);
        offset += 2;
        final snippet = utf8.decode(bytes.sublist(offset, offset + snipLen), allowMalformed: true);
        offset += snipLen;
        final modMs = bd.getInt64(offset, Endian.little);
        offset += 8;
        final hash = bd.getUint32(offset, Endian.little);
        offset += 4;
        final vec = Float32List(dims);
        for (var d = 0; d < dims; d++) {
          vec[d] = bd.getFloat32(offset, Endian.little);
          offset += 4;
        }
        loaded[path] = _VectorRecord(
          path: path,
          modifiedMs: modMs,
          snippetHash: hash,
          snippet: snippet,
          vector: vec,
        );
      }

      _records
        ..clear()
        ..addAll(loaded);
      _loadedEngineId = engId;
      state.value = state.value.copyWith(
        indexedCount: _records.length,
        totalCount: _records.length,
        engineId: engId,
        statusText: _records.isEmpty
            ? 'Vector index empty.'
            : 'Loaded ${_records.length} track vectors (${engId == EmbeddingGemmaService.nativeEngineId ? 'LiteRT 256-D' : 'Fallback 256-D'}).',
      );
      _diskLoaded = true;
    } on FormatException {
      rethrow;
    } catch (e) {
      debugPrint('GHOST_VECTOR_INDEX: failed reading ghost_vectors.bin: $e');
      _diskLoaded = true;
    }
  }

  Future<void> _quarantineIndexFile() async {
    try {
      final f = await _indexFile();
      if (f.existsSync()) {
        await f.rename('${f.path}.corrupt');
      }
    } catch (e) {
      debugPrint('GHOST_VECTOR_INDEX: quarantine failed: $e');
    }
  }

  Future<Uint8List?> exportIndexBytes() async {
    final f = await _indexFile();
    if (!f.existsSync()) return null;
    final bytes = await f.readAsBytes();
    if (bytes.isEmpty) return null;
    return bytes;
  }

  Future<void> importIndexBytes(Uint8List bytes) async {
    validateIndexBytes(bytes);
    final bd = ByteData.sublistView(bytes);
    if (bd.getUint32(0, Endian.little) != _magic ||
        bd.getUint32(4, Endian.little) != _formatVersion ||
        bd.getUint32(12, Endian.little) != EmbeddingGemmaService.dims) {
      throw const FormatException('ghost_vectors.bin restore has unsupported format');
    }
    final target = await _indexFile();
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    if (!tmp.existsSync() || tmp.lengthSync() != bytes.length) {
      if (tmp.existsSync()) await tmp.delete();
      throw const FileSystemException('ghost_vectors.bin restore verification failed');
    }
    await tmp.rename(target.path);
    _diskLoaded = false;
    _diskLoading = null;
    _warmLibrary = null;
    _revision++;
    await loadFromDiskIfNeeded();
  }

  Future<int> ensureIndexed(
    List<GhostTrack> library, {
    bool forceRebuild = false,
    bool readEmbeddedLyrics = true,
  }) async {
    final pending = _preparation;
    if (pending != null) {
      await pending;
      if (!forceRebuild && isWarmFor(library)) return _records.length;
      return ensureIndexed(
        library,
        forceRebuild: forceRebuild,
        readEmbeddedLyrics: readEmbeddedLyrics,
      );
    }
    _warmLibrary = null;
    _revision++;
    final snapshot = List<GhostTrack>.unmodifiable(library);
    final future = _prepareIndex(
      snapshot,
      forceRebuild: forceRebuild,
      readEmbeddedLyrics: readEmbeddedLyrics,
    );
    _preparation = future;
    try {
      return await future;
    } finally {
      _preparation = null;
    }
  }

  void _markPrepared(List<GhostTrack> library, int engineEpoch) {
    if (_cancelRequested ||
        _embedder.engineEpoch != engineEpoch ||
        _loadedEngineId != _embedder.activeEngineId ||
        _records.length != library.length) {
      return;
    }
    final coverage = <String, String>{
      for (final track in library) track.path: _trackSignature(track),
    };
    if (coverage.length != library.length ||
        coverage.keys.any((path) => !_records.containsKey(path))) {
      return;
    }
    _warmLibrary = coverage;
    _preparedEngineEpoch = engineEpoch;
  }

  Future<int> _prepareIndex(
    List<GhostTrack> library, {
    required bool forceRebuild,
    required bool readEmbeddedLyrics,
  }) async {
    try {
      await loadFromDiskIfNeeded();
    } on FormatException catch (e) {
      debugPrint('GHOST_VECTOR_INDEX: corrupt on-disk index, rebuilding: $e');
      await _quarantineIndexFile();
      _records.clear();
      _indexedMetadata.clear();
      _loadedEngineId = 0;
    }
    if (library.isEmpty) {
      state.value = state.value.copyWith(
        indexedCount: 0,
        totalCount: 0,
        statusText: 'Library empty — nothing to index.',
      );
      return 0;
    }
    if (state.value.isIndexing) return _records.length;

    final embedder = _embedder;
    await embedder.checkNativeAvailability();
    final targetEngineId = embedder.activeEngineId;
    final targetEngineEpoch = embedder.engineEpoch;
    final engineChanged = _loadedEngineId != targetEngineId;

    _cancelRequested = false;
    final validPaths = <String>{for (final t in library) t.path};
    _records.removeWhere((k, _) => !validPaths.contains(k));
    _indexedMetadata.removeWhere((k, _) => !validPaths.contains(k));

    final pendingTracks = <GhostTrack>[];
    final pendingModMs = <int>[];
    for (final track in library) {
      var modMs = 0;
      try {
        final f = File(track.path);
        if (f.existsSync()) {
          modMs = f.lastModifiedSync().millisecondsSinceEpoch;
        }
      } catch (e) {
        debugPrint('GHOST_VECTOR_INDEX: stat failed on ${track.path}: $e');
      }
      final existing = _records[track.path];
      if (forceRebuild ||
          engineChanged ||
          !embedder.isReadyForWarmSearch ||
          existing == null ||
          existing.modifiedMs != modMs ||
          _indexedMetadata[track.path] != _trackSignature(track)) {
        pendingTracks.add(track);
        pendingModMs.add(modMs);
      }
    }

    if (pendingTracks.isEmpty) {
      _loadedEngineId = targetEngineId;
      state.value = state.value.copyWith(
        indexedCount: _records.length,
        totalCount: library.length,
        engineId: targetEngineId,
        isIndexing: false,
        progress: 1.0,
        statusText: '${_records.length} tracks indexed (${targetEngineId == EmbeddingGemmaService.nativeEngineId ? 'LiteRT 256-D' : 'Fallback 256-D'}).',
      );
      _markPrepared(library, targetEngineEpoch);
      return _records.length;
    }

    if (engineChanged || forceRebuild) {
      _records.clear();
      _indexedMetadata.clear();
    }

    state.value = state.value.copyWith(
      isIndexing: true,
      indexedCount: _records.length,
      totalCount: library.length,
      engineId: targetEngineId,
      progress: 0.01,
      statusText: 'Indexing 0 / ${pendingTracks.length} tracks...',
    );

    final batchSize = targetEngineId == EmbeddingGemmaService.nativeEngineId ? 4 : 24;
    var processed = 0;
    try {
      for (var start = 0; start < pendingTracks.length; start += batchSize) {
        if (_cancelRequested) {
          throw StateError('Vector indexing canceled');
        }
        final end = math.min(start + batchSize, pendingTracks.length);
        final batchTracks = pendingTracks.sublist(start, end);
        final batchDocs = <String>[];
        final batchTitles = <String>[];
        final batchSnippets = <String>[];

        for (final t in batchTracks) {
          final doc = await _buildDocumentForTrack(t, readTags: readEmbeddedLyrics);
          batchDocs.add(doc.fullText);
          batchTitles.add(t.title);
          batchSnippets.add(doc.snippet);
        }

        final vectors = await embedder.embedBatch(
          batchDocs,
          titles: batchTitles,
          isDocument: true,
          requireStableEngine: true,
        );
        if (embedder.engineEpoch != targetEngineEpoch ||
            embedder.activeEngineId != targetEngineId ||
            vectors.length != batchTracks.length) {
          _records.clear();
          _indexedMetadata.clear();
          throw StateError('Embedding engine changed during vector preparation');
        }

        for (var i = 0; i < batchTracks.length; i++) {
          final tr = batchTracks[i];
          _indexedMetadata[tr.path] = _trackSignature(tr);
          _records[tr.path] = _VectorRecord(
            path: tr.path,
            modifiedMs: pendingModMs[start + i],
            snippetHash: _fnv32(batchDocs[i]),
            snippet: batchSnippets[i],
            vector: vectors[i],
          );
        }

        processed = end;
        final frac = processed / pendingTracks.length;
        state.value = state.value.copyWith(
          indexedCount: _records.length,
          totalCount: library.length,
          engineId: embedder.activeEngineId,
          isIndexing: true,
          progress: frac.clamp(0.0, 1.0),
          statusText: 'Indexing $processed / ${pendingTracks.length} tracks...',
        );
        await Future<void>.delayed(Duration.zero);
      }

      _loadedEngineId = embedder.activeEngineId;
      await _persistToDisk(_loadedEngineId);
      state.value = state.value.copyWith(
        indexedCount: _records.length,
        totalCount: library.length,
        engineId: _loadedEngineId,
        isIndexing: false,
        progress: 1.0,
        statusText: 'INDEXED ${_records.length} TRACKS ✓ (${_loadedEngineId == EmbeddingGemmaService.nativeEngineId ? 'LiteRT 256-D' : 'Fallback 256-D'})',
      );
      _markPrepared(library, targetEngineEpoch);
    } catch (e) {
      debugPrint('GHOST_VECTOR_INDEX: indexing interrupted: $e');
      if (_records.isNotEmpty) {
        _loadedEngineId = embedder.activeEngineId;
        await _persistToDisk(_loadedEngineId);
      }
      state.value = state.value.copyWith(
        indexedCount: _records.length,
        totalCount: library.length,
        isIndexing: false,
        progress: 0.0,
        statusText: '$e',
      );
    }
    return _records.length;
  }

  Future<List<GhostSemanticMatch>> searchForProposals(
    List<GhostTrack> library,
    String query, {
    int topK = 5,
    bool allowIndexing = true,
  }) async {
    if (library.isEmpty || query.trim().isEmpty || topK <= 0) return const [];
    final snapshot = List<GhostTrack>.unmodifiable(library);
    if (!allowIndexing) return searchWarm(snapshot, query, topK: topK);
    for (var attempt = 0; attempt < 2; attempt++) {
      final preparationEpoch = _embedder.engineEpoch;
      await ensureIndexed(
        snapshot,
        forceRebuild: attempt > 0,
        readEmbeddedLyrics: attempt == 0 && snapshot.length <= 160,
      );
      if (!isWarmFor(snapshot)) {
        if (_embedder.engineEpoch != preparationEpoch ||
            _loadedEngineId != _embedder.activeEngineId) {
          continue;
        }
        return const [];
      }
      final revision = _revision;
      final epoch = _embedder.engineEpoch;
      final vector = await _embedder.embed(
        query,
        isDocument: false,
        requireStableEngine: true,
      );
      if (_embedder.engineEpoch != epoch) continue;
      if (revision != _revision || !isWarmFor(snapshot)) return const [];
      return _rankPrepared(snapshot, query, vector, topK);
    }
    return const [];
  }

  Future<List<GhostSemanticMatch>> searchWarm(
    List<GhostTrack> library,
    String query, {
    int topK = 5,
  }) async {
    if (query.trim().isEmpty || topK <= 0 || !isWarmFor(library)) return const [];
    final vector = _embedder.embedIfWarm(query, isDocument: false);
    if (vector == null || !isWarmFor(library)) return const [];
    return _rankPrepared(library, query, vector, topK);
  }

  List<GhostSemanticMatch> _rankPrepared(
    List<GhostTrack> library,
    String query,
    Float32List vector,
    int topK,
  ) {
    final words = query
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.length >= 3)
        .toList();
    final matches = <GhostSemanticMatch>[];
    for (final track in library) {
      final record = _records[track.path]!;
      var score = EmbeddingGemmaService.cosine(vector, record.vector);
      if (words.isNotEmpty && record.snippet.isNotEmpty) {
        final snippet = record.snippet.toLowerCase();
        final hits = words.where(snippet.contains).length;
        if (hits > 0) score += 0.14 * (hits / words.length);
      }
      matches.add(GhostSemanticMatch(
        track: track,
        score: score,
        snippet: record.snippet,
      ));
    }
    matches.sort((a, b) => b.score.compareTo(a.score));
    return matches.take(topK).toList();
  }

  Future<List<GhostSemanticMatch>> search(
    List<GhostTrack> library,
    String query, {
    int topK = 5,
  }) async {
    if (library.isEmpty || query.trim().isEmpty) return const <GhostSemanticMatch>[];
    try {
      await loadFromDiskIfNeeded();
    } on FormatException catch (e) {
      debugPrint('GHOST_VECTOR_INDEX: corrupt on-disk index, rebuilding: $e');
    }

    final embedder = _embedder;
    await embedder.checkNativeAvailability();

    final qLower = query.toLowerCase();
    final qWords = qLower
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3)
        .toList();

    final nativeReadyForDirectSearch =
        embedder.activeEngineId == EmbeddingGemmaService.nativeEngineId &&
            _loadedEngineId == EmbeddingGemmaService.nativeEngineId &&
            _records.isNotEmpty &&
            !state.value.isIndexing;

    if (embedder.activeEngineId == EmbeddingGemmaService.nativeEngineId &&
        !nativeReadyForDirectSearch &&
        library.length > 4) {
      if (!state.value.isIndexing) {
        final fastTagRead = library.length <= 160;
        unawaited(ensureIndexed(library, readEmbeddedLyrics: fastTagRead));
      }
      final fallbackQueryVec = embedder.embedSyncFallback(query);
      final fastMatches = <GhostSemanticMatch>[];
      for (final track in library) {
        final existing = _records[track.path];
        final snip = existing?.snippet.isNotEmpty == true
            ? existing!.snippet
            : '${track.title} — ${track.artist}${track.album.isNotEmpty ? ' • ${track.album}' : ''}';
        final docVec = embedder.embedSyncFallback('${track.title} ${track.artist} ${track.album} $snip');
        var score = EmbeddingGemmaService.cosine(fallbackQueryVec, docVec);
        if (qWords.isNotEmpty && snip.isNotEmpty) {
          final snipLower = snip.toLowerCase();
          var hits = 0;
          for (final w in qWords) {
            if (snipLower.contains(w)) hits++;
          }
          if (hits > 0) {
            score += 0.14 * (hits / qWords.length);
          }
        }
        fastMatches.add(GhostSemanticMatch(track: track, score: score, snippet: snip));
      }
      fastMatches.sort((a, b) => b.score.compareTo(a.score));
      return fastMatches.take(topK).toList();
    }

    if (_records.isEmpty || _loadedEngineId != embedder.activeEngineId) {
      final fastTagRead = library.length <= 160;
      await ensureIndexed(library, readEmbeddedLyrics: fastTagRead);
    }

    final queryEngineBefore = embedder.activeEngineId;
    final queryVec = await embedder.embed(query, isDocument: false);
    final queryEngineAfter = embedder.activeEngineId;

    if (queryEngineAfter != _loadedEngineId || queryEngineBefore != queryEngineAfter) {
      await ensureIndexed(library, forceRebuild: true, readEmbeddedLyrics: false);
    }

    final trackByPath = <String, GhostTrack>{for (final t in library) t.path: t};
    final matches = <GhostSemanticMatch>[];

    for (final entry in _records.entries) {
      final track = trackByPath[entry.key];
      if (track == null) continue;
      final rec = entry.value;
      var score = EmbeddingGemmaService.cosine(queryVec, rec.vector);
      if (qWords.isNotEmpty && rec.snippet.isNotEmpty) {
        final snipLower = rec.snippet.toLowerCase();
        var hits = 0;
        for (final w in qWords) {
          if (snipLower.contains(w)) hits++;
        }
        if (hits > 0) {
          score += 0.14 * (hits / qWords.length);
        }
      }
      matches.add(GhostSemanticMatch(
        track: track,
        score: score,
        snippet: rec.snippet,
      ));
    }

    matches.sort((a, b) => b.score.compareTo(a.score));
    return matches.take(topK).toList();
  }

  Future<void> _persistToDisk(int engineId) async {
    try {
      final target = await _indexFile();
      final tmp = File('${target.path}.tmp');
      final builder = BytesBuilder(copy: false);

      final header = ByteData(20);
      header.setUint32(0, _magic, Endian.little);
      header.setUint32(4, _formatVersion, Endian.little);
      header.setUint32(8, engineId, Endian.little);
      header.setUint32(12, EmbeddingGemmaService.dims, Endian.little);
      header.setUint32(16, _records.length, Endian.little);
      builder.add(header.buffer.asUint8List());

      for (final rec in _records.values) {
        final pathBytes = utf8.encode(rec.path);
        final snipBytes = utf8.encode(rec.snippet);
        final meta = ByteData(4 + pathBytes.length + snipBytes.length + 12 + EmbeddingGemmaService.dims * 4);
        var off = 0;
        meta.setUint16(off, pathBytes.length, Endian.little);
        off += 2;
        final buf = meta.buffer.asUint8List();
        buf.setRange(off, off + pathBytes.length, pathBytes);
        off += pathBytes.length;
        meta.setUint16(off, snipBytes.length, Endian.little);
        off += 2;
        buf.setRange(off, off + snipBytes.length, snipBytes);
        off += snipBytes.length;
        meta.setInt64(off, rec.modifiedMs, Endian.little);
        off += 8;
        meta.setUint32(off, rec.snippetHash, Endian.little);
        off += 4;
        for (var d = 0; d < EmbeddingGemmaService.dims; d++) {
          meta.setFloat32(off, d < rec.vector.length ? rec.vector[d] : 0.0, Endian.little);
          off += 4;
        }
        builder.add(buf);
      }

      final payload = builder.takeBytes();
      await tmp.writeAsBytes(payload, flush: true);
      if (!tmp.existsSync() || tmp.lengthSync() != payload.length) {
        if (tmp.existsSync()) await tmp.delete();
        throw const FileSystemException('ghost_vectors.bin staging verification failed');
      }
      await tmp.rename(target.path);
    } catch (e) {
      debugPrint('GHOST_VECTOR_INDEX: failed writing ghost_vectors.bin: $e');
    }
  }

  static Future<({String fullText, String snippet})> _buildDocumentForTrack(
    GhostTrack track, {
    required bool readTags,
  }) async {
    var genre = '';
    var comment = '';
    var lyrics = '';

    final sidecarLrc = _readSidecarLyrics(track.path);
    if (sidecarLrc.isNotEmpty) {
      lyrics = sidecarLrc;
    }

    if (readTags) {
      final tags = await TagIO.read(track.path, withArtwork: false);
      genre = (tags['GENRE'] ?? '').trim();
      comment = (tags['COMMENT'] ?? '').trim();
      if (lyrics.isEmpty) {
        lyrics = _cleanLyrics(tags['LYRICS'] ?? '');
      }
    }

    if (lyrics.length > 650) {
      lyrics = lyrics.substring(0, 650);
    }

    final parts = <String>[
      track.title,
      if (track.artist.isNotEmpty && !track.artist.toLowerCase().startsWith('unknown'))
        'by ${track.artist}',
      if (track.album.isNotEmpty && !track.album.toLowerCase().startsWith('unknown'))
        'album ${track.album}',
      if (genre.isNotEmpty) 'genre $genre',
      if (comment.isNotEmpty && comment.length <= 160) comment,
      if (lyrics.isNotEmpty) 'lyrics: $lyrics',
    ];
    final full = parts.join(' | ');
    final snipParts = <String>[
      if (genre.isNotEmpty) genre,
      if (lyrics.isNotEmpty) (lyrics.length > 140 ? '${lyrics.substring(0, 140)}...' : lyrics),
    ];
    return (fullText: full, snippet: snipParts.join(' • '));
  }

  static String _readSidecarLyrics(String audioPath) {
    final dot = audioPath.lastIndexOf('.');
    if (dot <= 0) return '';
    final stem = audioPath.substring(0, dot);
    for (final ext in const <String>['.lrc', '.txt']) {
      try {
        final f = File('$stem$ext');
        if (f.existsSync() && f.lengthSync() <= 128 * 1024) {
          return _cleanLyrics(f.readAsStringSync());
        }
      } catch (_) {}
    }
    return '';
  }

  static String _cleanLyrics(String raw) {
    if (raw.trim().isEmpty) return '';
    final lines = <String>[];
    for (final line in raw.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || _lrcMetaTag.hasMatch(trimmed)) continue;
      final stripped = trimmed.replaceAll(_lrcTimeTag, '').trim();
      if (stripped.isNotEmpty) {
        lines.add(stripped);
      }
    }
    return lines.join(' ');
  }

  static int _fnv32(String s) {
    var h = 0x811c9dc5;
    for (var i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }
}
