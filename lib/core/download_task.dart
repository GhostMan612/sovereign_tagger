// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

/// Download task state machine + persistent queue model.
///
/// Fresh Dart implementation of the Seal V2 task shape
/// (`track1-seal.md` §4.3 D-4 / §4.6 D-4: `Task.kt` ordinals,
/// `DownloaderV2` restore demotion, whole-queue persistence).
/// No Seal code is pasted — the states, ordinals, and restore rules
/// are behavioural facts re-expressed here.
///
/// What this file is: the *model* — states, the restore-demotion
/// rule, JSON (de)serialisation, and a file-backed store. It is wired
/// into the grabber tab since #210 (`tab_grabber.dart`: every download
/// creates a `DownloadTask`, persisted on transitions, restore-on-startup
/// with an UNFINISHED DOWNLOADS section). The foreground-service lifetime
/// rule is still a follow-up — no service exists yet. The model is
/// deliberately free of Flutter imports so it is unit-testable with
/// plain `flutter test`.
///
/// Deliberate divergences from Seal (pass-2 pitfalls):
/// - decode failure does NOT silently drop the whole queue
///   (Seal `PreferenceUtil.kt:446-450` → `emptyMap()`). A corrupt
///   file loads as empty *with* `corrupt: true` and the file is left
///   in place as evidence; a single bad record is skipped and
///   counted, and the good records survive.
/// - state is persisted by *name*, not ordinal, so a future reorder
///   of the enum cannot reinterpret stored tasks.
/// - writes are atomic (temp file + rename), per the Tagger rule
///   against Seal/Kid3-style two-save dances.
library;

import 'dart:convert';
import 'dart:io';

/// Scheduler ordinals, after Seal's `Task` states (`Task.kt:104-117`).
/// The scheduler starts the lowest-ordinal runnable task first, so
/// downloads sort before info fetches.
enum DownloadTaskState {
  running(0),
  readyWithInfo(1),
  fetchingInfo(2),
  idle(3),
  canceled(4),
  error(5),
  completed(6);

  const DownloadTaskState(this.ordinal);

  final int ordinal;

  /// Terminal states never restart implicitly; a restart creates a
  /// fresh task (Seal's `Restartable` split).
  bool get isTerminal =>
      this == canceled || this == error || this == completed;

  static DownloadTaskState fromName(String name) {
    for (final state in DownloadTaskState.values) {
      if (state.name == name) return state;
    }
    throw FormatException('Unknown DownloadTaskState: $name');
  }
}

/// What a failed task was doing when it failed — Seal's `Error` action
/// (`FetchInfo` | `Download`). The restore rule needs it to say what
/// was interrupted.
enum DownloadTaskErrorAction {
  fetchInfo,
  download;

  static DownloadTaskErrorAction fromName(String name) {
    for (final action in DownloadTaskErrorAction.values) {
      if (action.name == name) return action;
    }
    throw FormatException('Unknown DownloadTaskErrorAction: $name');
  }
}

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.formatId,
    required this.exportMode,
    required this.isVideo,
    required this.isPlaylist,
    required this.label,
    this.state = DownloadTaskState.idle,
    this.progress = 0,
    this.error,
    this.errorAction,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String url;

  /// yt-dlp format selector (e.g. `bestaudio/best`, `22+140`).
  final String formatId;

  /// Export mode at enqueue time (`m4a` / `mp3` / `original`).
  final String exportMode;
  final bool isVideo;
  final bool isPlaylist;
  final String label;

  DownloadTaskState state;

  /// 0.0–1.0. Kept on `running → canceled` restore (Seal keeps the
  /// progress on a `Running` demotion); dropped on `readyWithInfo`.
  double progress;

  /// Human-readable failure, if any. The raw report is never the
  /// whole story: see `errorAction`.
  String? error;
  DownloadTaskErrorAction? errorAction;

  final int createdAtMs;
  int updatedAtMs;

  /// Restore demotion (Seal `DownloaderV2.kt:124-148`): a task that
  /// was mid-flight when the app died must never resume as running.
  /// - `fetchingInfo` / `idle` → `canceled`, action `fetchInfo`.
  /// - `running` → `canceled`, action `download`, progress kept.
  /// - `readyWithInfo` → `canceled`, action `download`, progress reset.
  /// - `error` / `canceled` / `completed` are preserved as-is.
  DownloadTask demoteForRestore() {
    switch (state) {
      case DownloadTaskState.fetchingInfo:
      case DownloadTaskState.idle:
        state = DownloadTaskState.canceled;
        errorAction = DownloadTaskErrorAction.fetchInfo;
      case DownloadTaskState.running:
        state = DownloadTaskState.canceled;
        errorAction = DownloadTaskErrorAction.download;
      case DownloadTaskState.readyWithInfo:
        state = DownloadTaskState.canceled;
        errorAction = DownloadTaskErrorAction.download;
        progress = 0;
      case DownloadTaskState.canceled:
      case DownloadTaskState.error:
      case DownloadTaskState.completed:
        break;
    }
    return this;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'formatId': formatId,
        'exportMode': exportMode,
        'isVideo': isVideo,
        'isPlaylist': isPlaylist,
        'label': label,
        'state': state.name,
        'progress': progress,
        'error': error,
        'errorAction': errorAction?.name,
        'createdAtMs': createdAtMs,
        'updatedAtMs': updatedAtMs,
      };

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final url = json['url'];
    final formatId = json['formatId'];
    final exportMode = json['exportMode'];
    final label = json['label'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Download task id is missing');
    }
    if (url is! String || url.isEmpty) {
      throw const FormatException('Download task url is missing');
    }
    if (formatId is! String || formatId.isEmpty) {
      throw const FormatException('Download task formatId is missing');
    }
    if (exportMode is! String || exportMode.isEmpty) {
      throw const FormatException('Download task exportMode is missing');
    }
    if (label is! String) {
      throw const FormatException('Download task label is missing');
    }
    final stateName = json['state'];
    if (stateName is! String) {
      throw const FormatException('Download task state is missing');
    }
    final progress = json['progress'];
    if (progress != null && progress is! num) {
      throw const FormatException('Download task progress is not a number');
    }
    final error = json['error'];
    if (error != null && error is! String) {
      throw const FormatException('Download task error is not a string');
    }
    final errorActionName = json['errorAction'];
    if (errorActionName != null && errorActionName is! String) {
      throw const FormatException('Download task errorAction is not a string');
    }
    final createdAtMs = json['createdAtMs'];
    final updatedAtMs = json['updatedAtMs'];
    if (createdAtMs is! num || updatedAtMs is! num) {
      throw const FormatException('Download task timestamps are missing');
    }
    return DownloadTask(
      id: id,
      url: url,
      formatId: formatId,
      exportMode: exportMode,
      isVideo: json['isVideo'] == true,
      isPlaylist: json['isPlaylist'] == true,
      label: label,
      state: DownloadTaskState.fromName(stateName),
      progress: (progress as num?)?.toDouble() ?? 0,
      error: error as String?,
      errorAction: errorActionName == null
          ? null
          : DownloadTaskErrorAction.fromName(errorActionName),
      createdAtMs: createdAtMs.toInt(),
      updatedAtMs: updatedAtMs.toInt(),
    );
  }
}

class DownloadTaskLoadResult {
  const DownloadTaskLoadResult({
    required this.tasks,
    required this.skipped,
    required this.corrupt,
  });

  /// Tasks that parsed. Already demoted for restore.
  final List<DownloadTask> tasks;

  /// Records skipped for failing to parse (whole file still counted
  /// as loaded, not lost).
  final int skipped;

  /// True when the file itself was unreadable or not valid JSON.
  /// The file is left in place as evidence; the caller decides
  /// whether to clear it.
  final bool corrupt;
}

/// File-backed download-task queue.
///
/// One JSON file, `download_tasks.json`, holding
/// `{"version": 1, "tasks": [...]}`. Completed tasks are not
/// persisted (Seal filters `Completed` out of the backup entirely).
/// Saves are atomic: write to a temp file in the same directory,
/// then rename over the snapshot.
class DownloadTaskStore {
  DownloadTaskStore(this.directory);

  final Directory directory;

  static const String fileName = 'download_tasks.json';

  File get _file => File('${directory.path}/$fileName');

  /// Serialises concurrent saves in call order. The tab fires saves
  /// fire-and-forget, so without this two saves interleave and the last
  /// rename wins regardless of call order: a stale snapshot resurrects
  /// a dropped task (cancel flake) or wipes a live one (retry flake).
  /// Chaining the writes makes the file end in the state of the last
  /// CALLED save. A failed write never breaks the chain.
  Future<void> _saveQueue = Future<void>.value();

  Future<DownloadTaskLoadResult> load() async {
    final file = _file;
    if (!await file.exists()) {
      return const DownloadTaskLoadResult(tasks: [], skipped: 0, corrupt: false);
    }
    late final String raw;
    try {
      raw = await file.readAsString();
    } on FileSystemException {
      return const DownloadTaskLoadResult(tasks: [], skipped: 0, corrupt: true);
    }
    late final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return const DownloadTaskLoadResult(tasks: [], skipped: 0, corrupt: true);
    }
    if (decoded is! Map<String, dynamic>) {
      return const DownloadTaskLoadResult(tasks: [], skipped: 0, corrupt: true);
    }
    final rawTasks = decoded['tasks'];
    if (rawTasks is! List) {
      return const DownloadTaskLoadResult(tasks: [], skipped: 0, corrupt: true);
    }
    final tasks = <DownloadTask>[];
    var skipped = 0;
    for (final entry in rawTasks) {
      if (entry is! Map<String, dynamic>) {
        skipped++;
        continue;
      }
      try {
        tasks.add(DownloadTask.fromJson(entry).demoteForRestore());
      } on FormatException {
        skipped++;
      }
    }
    tasks.sort((a, b) {
      final byState = a.state.ordinal.compareTo(b.state.ordinal);
      if (byState != 0) return byState;
      return a.createdAtMs.compareTo(b.createdAtMs);
    });
    return DownloadTaskLoadResult(tasks: tasks, skipped: skipped, corrupt: false);
  }

  Future<void> save(List<DownloadTask> tasks) async {
    // Snapshot the payload synchronously, before any await: task objects
    // are mutated in place by the tab, so serialising here freezes this
    // save's content. Building the JSON after the first await would let
    // a later mutation leak into an in-flight save.
    final live = tasks
        .where((t) => t.state != DownloadTaskState.completed)
        .toList()
      ..sort((a, b) {
        final byState = a.state.ordinal.compareTo(b.state.ordinal);
        if (byState != 0) return byState;
        return a.createdAtMs.compareTo(b.createdAtMs);
      });
    final payload = jsonEncode({
      'version': 1,
      'tasks': [for (final task in live) task.toJson()],
    });
    final run = _saveQueue.catchError((_) {}).then((_) => _write(payload));
    _saveQueue = run.catchError((_) {});
    return run;
  }

  Future<void> _write(String payload) async {
    await directory.create(recursive: true);
    final tmp = File(
        '${directory.path}/$fileName.tmp-${DateTime.now().microsecondsSinceEpoch}');
    await tmp.writeAsString(payload, flush: true);
    await tmp.rename(_file.path);
  }

  Future<void> clear() async {
    final run = _saveQueue.catchError((_) {}).then((_) async {
      final file = _file;
      if (await file.exists()) {
        await file.delete();
      }
    });
    _saveQueue = run.catchError((_) {});
    return run;
  }
}
