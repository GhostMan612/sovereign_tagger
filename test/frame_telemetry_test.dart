// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:ui' show FrameTiming;

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/frame_telemetry.dart';

FrameTiming timing({required int buildUs, required int rasterUs}) {
  return FrameTiming(
    vsyncStart: 0,
    buildStart: 1000,
    buildFinish: 1000 + buildUs,
    rasterStart: 1000 + buildUs,
    rasterFinish: 1000 + buildUs + rasterUs,
    rasterFinishWallTime: 1000 + buildUs + rasterUs,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FrameTelemetry.instance.reset();
    FrameTelemetry.instance.setSurface('boot');
  });

  tearDown(() {
    FrameTelemetry.instance.stop();
    FrameTelemetry.instance.reset();
    FrameTelemetry.instance.setSurface('boot');
  });

  test('empty telemetry reports no frames', () {
    expect(FrameTelemetry.instance.snapshot(), isEmpty);
    expect(
      FrameTelemetry.instance.summary(),
      'No frames recorded yet.',
    );
  });

  test('record counts frames and measures average and worst', () {
    final telemetry = FrameTelemetry.instance;
    telemetry.record('workbench', timing(buildUs: 8000, rasterUs: 4000));
    telemetry.record('workbench', timing(buildUs: 6000, rasterUs: 2000));
    final stats = telemetry.snapshot()['workbench']!;
    expect(stats.frames, 2);
    expect(stats.jankFrames, 0);
    expect(stats.averageMs, 10.0);
    expect(stats.worstMs, 12.0);
  });

  test('frame over the 16ms budget counts as jank', () {
    final telemetry = FrameTelemetry.instance;
    telemetry.record('library', timing(buildUs: 12000, rasterUs: 12000));
    telemetry.record('library', timing(buildUs: 16000, rasterUs: 0));
    final stats = telemetry.snapshot()['library']!;
    expect(stats.frames, 2);
    expect(stats.jankFrames, 1);
    expect(stats.worstMs, 24.0);
  });

  test('summary lists one line per surface, sorted', () {
    final telemetry = FrameTelemetry.instance;
    telemetry.record('workbench', timing(buildUs: 8000, rasterUs: 4000));
    telemetry.record('library', timing(buildUs: 12000, rasterUs: 12000));
    expect(
      telemetry.summary(),
      'library: 1 frames, 1 jank (>16ms), avg 24.0ms, worst 24.0ms\n'
      'workbench: 1 frames, 0 jank (>16ms), avg 12.0ms, worst 12.0ms',
    );
  });

  test('setSurfaceForTab maps tab indices and ignores bad indices', () {
    final telemetry = FrameTelemetry.instance;
    telemetry.setSurfaceForTab(3);
    expect(telemetry.currentSurface, 'workbench');
    telemetry.setSurfaceForTab(4);
    expect(telemetry.currentSurface, 'library');
    telemetry.setSurfaceForTab(9);
    expect(telemetry.currentSurface, 'library');
    telemetry.setSurfaceForTab(-1);
    expect(telemetry.currentSurface, 'library');
  });

  test('start and stop are idempotent', () {
    final telemetry = FrameTelemetry.instance;
    expect(telemetry.isRunning, isFalse);
    telemetry.start();
    expect(telemetry.isRunning, isTrue);
    telemetry.start();
    expect(telemetry.isRunning, isTrue);
    telemetry.stop();
    expect(telemetry.isRunning, isFalse);
    telemetry.stop();
    expect(telemetry.isRunning, isFalse);
  });

  test('reset clears every surface', () {
    final telemetry = FrameTelemetry.instance;
    telemetry.record('workbench', timing(buildUs: 1000, rasterUs: 1000));
    expect(telemetry.snapshot(), isNotEmpty);
    telemetry.reset();
    expect(telemetry.snapshot(), isEmpty);
    expect(telemetry.summary(), 'No frames recorded yet.');
  });
}
