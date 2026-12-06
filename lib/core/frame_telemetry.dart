// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/scheduler.dart';

class FrameSurfaceStats {
  const FrameSurfaceStats({
    required this.frames,
    required this.jankFrames,
    required this.totalCost,
    required this.worstCost,
  });

  final int frames;
  final int jankFrames;
  final Duration totalCost;
  final Duration worstCost;

  double get averageMs =>
      frames == 0 ? 0 : totalCost.inMicroseconds / frames / 1000;
  double get worstMs => worstCost.inMicroseconds / 1000;
}

class _MutableStats {
  int frames = 0;
  int jankFrames = 0;
  Duration totalCost = Duration.zero;
  Duration worstCost = Duration.zero;

  FrameSurfaceStats snapshot() => FrameSurfaceStats(
        frames: frames,
        jankFrames: jankFrames,
        totalCost: totalCost,
        worstCost: worstCost,
      );
}

class FrameTelemetry {
  FrameTelemetry._();

  static final FrameTelemetry instance = FrameTelemetry._();

  static const Duration jankBudget = Duration(milliseconds: 16);

  static const List<String> tabSurfaces = [
    'grabber',
    'forge',
    'pipeline',
    'workbench',
    'library',
  ];

  String currentSurface = 'boot';

  final Map<String, _MutableStats> _stats = {};

  bool _running = false;

  bool get isRunning => _running;

  void start() {
    if (_running) return;
    _running = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void stop() {
    if (!_running) return;
    _running = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }

  void setSurface(String surface) {
    currentSurface = surface;
  }

  void setSurfaceForTab(int index) {
    if (index < 0 || index >= tabSurfaces.length) return;
    currentSurface = tabSurfaces[index];
  }

  void record(String surface, FrameTiming timing) {
    final cost = timing.buildDuration + timing.rasterDuration;
    final entry = _stats.putIfAbsent(surface, _MutableStats.new);
    entry.frames += 1;
    entry.totalCost += cost;
    if (cost > entry.worstCost) entry.worstCost = cost;
    if (cost > jankBudget) entry.jankFrames += 1;
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      record(currentSurface, timing);
    }
  }

  Map<String, FrameSurfaceStats> snapshot() {
    return _stats.map(
      (surface, entry) => MapEntry(surface, entry.snapshot()),
    );
  }

  String summary() {
    if (_stats.isEmpty) return 'No frames recorded yet.';
    final lines = <String>[];
    final surfaces = _stats.keys.toList()..sort();
    for (final surface in surfaces) {
      final stats = _stats[surface]!.snapshot();
      lines.add(
        '$surface: ${stats.frames} frames, '
        '${stats.jankFrames} jank (>${jankBudget.inMilliseconds}ms), '
        'avg ${stats.averageMs.toStringAsFixed(1)}ms, '
        'worst ${stats.worstMs.toStringAsFixed(1)}ms',
      );
    }
    return lines.join('\n');
  }

  void reset() {
    _stats.clear();
  }
}
