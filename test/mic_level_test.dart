// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/mic_level.dart';

void main() {
  test('silence maps to zero amp', () {
    expect(micPeakToAmp(0), 0.0);
  });

  test('full-scale peak maps to one', () {
    expect(micPeakToAmp(32767), 1.0);
  });

  test('half-scale peak maps to half amp', () {
    expect(micPeakToAmp(16384), closeTo(0.5, 0.001));
  });

  test('negative peak maps by magnitude', () {
    expect(micPeakToAmp(-32767), 1.0);
    expect(micPeakToAmp(-16384), closeTo(0.5, 0.001));
  });

  test('over-full-scale peak clamps to one', () {
    expect(micPeakToAmp(40000), 1.0);
    expect(micPeakToAmp(-40000), 1.0);
  });

  test('non-positive full scale maps to zero', () {
    expect(micPeakToAmp(100, fullScale: 0), 0.0);
    expect(micPeakToAmp(100, fullScale: -5), 0.0);
  });

  test('amp bars keep at most 48 entries', () {
    var bars = const <double>[];
    for (var i = 0; i < 60; i++) {
      bars = pushAmpBar(bars, i / 60);
    }
    expect(bars.length, 48);
    expect(bars.first, closeTo(12 / 60, 0.001));
    expect(bars.last, closeTo(59 / 60, 0.001));
  });

  test('amp bar level clamps to unit range', () {
    expect(pushAmpBar(const <double>[], 1.5), <double>[1.0]);
    expect(pushAmpBar(const <double>[], -0.5), <double>[0.0]);
  });
}
