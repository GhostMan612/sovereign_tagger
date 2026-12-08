// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class PipelineBatchStatus {
  static const String pending = 'PENDING';
  static const String done = 'DONE';
  static const String failed = 'FAILED';
}

class PipelineBatchRecord {
  const PipelineBatchRecord({
    required this.path,
    required this.uri,
    required this.filename,
    required this.tags,
    required this.bucket,
    required this.log,
  });

  final String path;
  final String? uri;
  final String filename;
  final Map<String, String> tags;
  final String bucket;
  final String log;

  factory PipelineBatchRecord.forPersist({
    required String path,
    required String? uri,
    required String filename,
    required Map<String, String> tags,
    required String bucket,
    required String log,
  }) {
    final persistedTags = Map<String, String>.from(tags)..remove('ARTWORK_BASE64');
    return PipelineBatchRecord(
      path: path,
      uri: uri,
      filename: filename,
      tags: persistedTags,
      bucket: bucket,
      log: log,
    );
  }

  String get status => bucket == 'PROCESSED'
      ? PipelineBatchStatus.done
      : bucket == 'FAILED'
          ? PipelineBatchStatus.failed
          : PipelineBatchStatus.pending;

  Map<String, dynamic> toJson() => {
        'path': path,
        if (uri != null) 'uri': uri,
        'filename': filename,
        'tags': tags,
        'bucket': bucket,
        'log': log,
      };

  factory PipelineBatchRecord.fromJson(Map<String, dynamic> json) {
    final path = json['path'];
    final filename = json['filename'];
    final bucket = json['bucket'];
    final log = json['log'];
    if (path is! String || path.isEmpty) {
      throw const FormatException('Pipeline batch item path is missing');
    }
    if (filename is! String) {
      throw const FormatException('Pipeline batch item filename is not a string');
    }
    if (bucket is! String || bucket.isEmpty) {
      throw const FormatException('Pipeline batch item bucket is missing');
    }
    if (log is! String) {
      throw const FormatException('Pipeline batch item log is not a string');
    }
    final uri = json['uri'];
    if (uri != null && uri is! String) {
      throw const FormatException('Pipeline batch item uri is not a string');
    }
    final rawTags = json['tags'];
    if (rawTags is! Map) {
      throw const FormatException('Pipeline batch item tags are missing');
    }
    final tags = <String, String>{};
    for (final entry in rawTags.entries) {
      if (entry.value is! String) {
        throw const FormatException('Pipeline batch item tag value is not a string');
      }
      tags[entry.key.toString()] = entry.value as String;
    }
    return PipelineBatchRecord(
      path: path,
      uri: uri as String?,
      filename: filename,
      tags: tags,
      bucket: bucket,
      log: log,
    );
  }
}

class PipelineBatchStore {
  PipelineBatchStore({Directory? directory}) : _directoryOverride = directory;

  static final PipelineBatchStore instance = PipelineBatchStore();

  static const int schemaVersion = 1;
  static const String fileName = 'pipeline_batch.json';

  final Directory? _directoryOverride;
  Future<void> _pendingSave = Future<void>.value();

  Future<Directory> _resolveDirectory() async {
    if (_directoryOverride != null) return _directoryOverride!;
    final directory = await getApplicationDocumentsDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> _resolveFile() async {
    final directory = await _resolveDirectory();
    return File('${directory.path}/$fileName');
  }

  Future<List<PipelineBatchRecord>> load() async {
    try {
      final file = await _resolveFile();
      if (!await file.exists()) return const [];
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Pipeline batch store is not an object');
      }
      final version = decoded['schemaVersion'];
      if (version != null && version != schemaVersion) {
        throw FormatException('Unsupported pipeline batch schema version $version');
      }
      final rawItems = decoded['items'];
      if (rawItems is! List) {
        throw const FormatException('Pipeline batch items are missing');
      }
      final out = <PipelineBatchRecord>[];
      for (final entry in rawItems) {
        try {
          if (entry is! Map) {
            throw const FormatException('Pipeline batch item is not an object');
          }
          out.add(PipelineBatchRecord.fromJson(entry.cast<String, dynamic>()));
        } catch (error) {
          debugPrint('PIPELINE: Skipping unreadable batch item: $error');
        }
      }
      return out;
    } catch (error) {
      debugPrint('PIPELINE: Failed to load $fileName: $error');
      return const [];
    }
  }

  Future<void> save(List<PipelineBatchRecord> items) {
    final next = _pendingSave.then((_) => _writeSnapshot(items));
    _pendingSave = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('PIPELINE: Atomic batch save failed: $error');
      },
    );
    return next;
  }

  Future<void> _writeSnapshot(List<PipelineBatchRecord> items) async {
    final file = await _resolveFile();
    final part = File('${file.path}.part');
    try {
      await part.writeAsString(
        jsonEncode({
          'schemaVersion': schemaVersion,
          'items': items.map((item) => item.toJson()).toList(),
        }),
        flush: true,
      );
      await part.rename(file.path);
    } finally {
      if (await part.exists()) await part.delete();
    }
  }

  Future<void> clear() async {
    final file = await _resolveFile();
    if (await file.exists()) await file.delete();
  }
}
