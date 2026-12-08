// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_service.dart';
import 'package:sovereign_tagger/core/eq15_contract.dart';
import 'package:sovereign_tagger/core/frame_telemetry.dart';
import 'package:sovereign_tagger/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('benchmark: frame telemetry record throughput', () {
    final telemetry = FrameTelemetry.instance;
    telemetry.reset();
    final stopwatch = Stopwatch()..start();
    for (var i = 0; i < 20000; i++) {
      telemetry.record(
        'workbench',
        FrameTiming(
          vsyncStart: i * 16000,
          buildStart: i * 16000 + 1000,
          buildFinish: i * 16000 + 9000,
          rasterStart: i * 16000 + 9000,
          rasterFinish: i * 16000 + 13000,
          rasterFinishWallTime: i * 16000 + 13000,
        ),
      );
    }
    stopwatch.stop();
    final summary = telemetry.summary();
    telemetry.reset();
    debugPrint('T4C BENCHMARK BASELINE frame_record_20k_ms=${stopwatch.elapsedMilliseconds}');
    expect(summary, contains('workbench: 20000 frames'));
    expect(stopwatch.elapsedMilliseconds, lessThan(5000));
  });

  test('benchmark: EQ gain validation throughput', () {
    final gains = List<double>.generate(15, (i) => (i - 7).toDouble());
    final stopwatch = Stopwatch()..start();
    for (var i = 0; i < 5000; i++) {
      final validated = Eq15Contract.validateGains(gains);
      expect(validated.length, 15);
    }
    stopwatch.stop();
    debugPrint('T4C BENCHMARK BASELINE eq_validate_5k_ms=${stopwatch.elapsedMilliseconds}');
    expect(stopwatch.elapsedMilliseconds, lessThan(5000));
  });

  test('benchmark: 256-dim cosine throughput', () {
    final rng = math.Random(42);
    final a = Float32List.fromList(
      List<double>.generate(256, (_) => rng.nextDouble() - 0.5),
    );
    final b = Float32List.fromList(
      List<double>.generate(256, (_) => rng.nextDouble() - 0.5),
    );
    var total = 0.0;
    final stopwatch = Stopwatch()..start();
    for (var i = 0; i < 10000; i++) {
      total += EmbeddingGemmaService.cosine(a, b);
    }
    stopwatch.stop();
    debugPrint('T4C BENCHMARK BASELINE cosine256_10k_ms=${stopwatch.elapsedMilliseconds} total=$total');
    expect(total.isFinite, isTrue);
    expect(stopwatch.elapsedMilliseconds, lessThan(5000));
  });

  test('benchmark: sentinel JSON snapshot encode/decode + linear byUri scan', () {
    final hits = List<Map<String, Object>>.generate(500, (i) {
      return <String, Object>{
        'id': 'hit-$i',
        'uri': 'content://media/$i',
        'status': 'open',
        'severity': 'minor',
        'issues': <String>['name_mismatch'],
        'displayName': 'Track $i',
        'expectedName': 'Track $i',
        'path': '/music/track_$i.mp3',
      };
    });
    final payload = <String, Object>{
      'schemaVersion': 1,
      'hits': hits,
    };
    final stopwatch = Stopwatch()..start();
    final encoded = jsonEncode(payload);
    final decoded = jsonDecode(encoded) as Map<String, dynamic>;
    final decodedHits = decoded['hits'] as List<dynamic>;
    final scanStopwatch = Stopwatch()..start();
    Map<String, dynamic>? found;
    for (final hit in decodedHits) {
      final entry = hit as Map<String, dynamic>;
      if (entry['uri'] == 'content://media/499') {
        found = entry;
        break;
      }
    }
    scanStopwatch.stop();
    stopwatch.stop();
    debugPrint('T4C BENCHMARK BASELINE sentinel_json_500_encode_decode_ms=${stopwatch.elapsedMilliseconds} byUri_scan_ms=${scanStopwatch.elapsedMicroseconds ~/ 1000} encoded_bytes=${encoded.length}');
    expect(decodedHits.length, 500);
    expect(found?['id'], 'hit-499');
    expect(stopwatch.elapsedMilliseconds, lessThan(5000));
  });

  testWidgets('benchmark: startup time to first splash frame', (tester) async {
    final stopwatch = Stopwatch()..start();
    await tester.pumpWidget(const SovereignApp());
    await tester.pump();
    stopwatch.stop();
    debugPrint('T4C BENCHMARK BASELINE startup_first_frame_ms=${stopwatch.elapsedMilliseconds}');
    expect(find.byType(SplashScreen), findsOneWidget);
    // Drain the splash boot sequence's delay chain (400 + 500 + 400 +
    // 800 ms) before the test ends, or its pending timer trips the
    // post-test invariant. Pump the app out first so the final
    // navigation is skipped via the mounted guard and MainShell never
    // mounts. The measurement above is already stopped, so this
    // changes no assertion.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
    expect(stopwatch.elapsedMilliseconds, lessThan(5000));
  });
}
