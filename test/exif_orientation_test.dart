// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/exif_orientation.dart';

void main() {
  group('ExifOrientation fromExifCode (Aves Metadata.kt mapping)', () {
    test('Orientation 1 is identity', () {
      const o = ExifOrientation(rotationDegrees: 0, isFlipped: false);
      expect(ExifOrientation.fromExifCode(1), o);
      expect(o.isIdentity, isTrue);
      expect(o.quarterTurns, 0);
      expect(o.swapsDimensions, isFalse);
    });

    test('Orientation 2 is flip only', () {
      final o = ExifOrientation.fromExifCode(2);
      expect(o.rotationDegrees, 0);
      expect(o.isFlipped, isTrue);
      expect(o.quarterTurns, 0);
      expect(o.swapsDimensions, isFalse);
    });

    test('Orientation 3 is 180 degrees, no flip', () {
      final o = ExifOrientation.fromExifCode(3);
      expect(o.rotationDegrees, 180);
      expect(o.isFlipped, isFalse);
      expect(o.quarterTurns, 2);
      expect(o.swapsDimensions, isFalse);
    });

    test('Orientation 4 is 180 degrees plus flip', () {
      final o = ExifOrientation.fromExifCode(4);
      expect(o.rotationDegrees, 180);
      expect(o.isFlipped, isTrue);
      expect(o.quarterTurns, 2);
      expect(o.swapsDimensions, isFalse);
    });

    test('Orientation 5 (transpose) is 270 degrees plus flip', () {
      final o = ExifOrientation.fromExifCode(5);
      expect(o.rotationDegrees, 270);
      expect(o.isFlipped, isTrue);
      expect(o.quarterTurns, 3);
      expect(o.swapsDimensions, isTrue);
    });

    test('Orientation 6 is 90 degrees, no flip', () {
      final o = ExifOrientation.fromExifCode(6);
      expect(o.rotationDegrees, 90);
      expect(o.isFlipped, isFalse);
      expect(o.quarterTurns, 1);
      expect(o.swapsDimensions, isTrue);
      expect(o.isRotated, isTrue);
    });

    test('Orientation 7 (transverse) is 90 degrees plus flip', () {
      final o = ExifOrientation.fromExifCode(7);
      expect(o.rotationDegrees, 90);
      expect(o.isFlipped, isTrue);
      expect(o.quarterTurns, 1);
      expect(o.swapsDimensions, isTrue);
    });

    test('Orientation 8 is 270 degrees, no flip', () {
      final o = ExifOrientation.fromExifCode(8);
      expect(o.rotationDegrees, 270);
      expect(o.isFlipped, isFalse);
      expect(o.quarterTurns, 3);
      expect(o.swapsDimensions, isTrue);
    });

    test('Unknown codes fall back to identity', () {
      expect(ExifOrientation.fromExifCode(0).isIdentity, isTrue);
      expect(ExifOrientation.fromExifCode(9).isIdentity, isTrue);
      expect(ExifOrientation.fromExifCode(-1).isIdentity, isTrue);
    });
  });

  group('ExifOrientation round-trip', () {
    test('fromExifCode then toExifCode returns the code, for all 8', () {
      for (var code = 1; code <= 8; code++) {
        expect(
          ExifOrientation.fromExifCode(code).toExifCode(),
          code,
          reason: 'EXIF code $code must round-trip',
        );
      }
    });
  });

  group('ExifOrientation agrees with ExifOrientation.kt', () {
    // Tagger's Kotlin helper (`android/.../ExifOrientation.kt`,
    // `transformFor`) maps each EXIF code to (rotateDegrees, flipH, flipV)
    // and `StorageBridge.applyExifRotation` builds the matrix as
    // postScale(flipH ? -1 : 1, flipV ? -1 : 1) then postRotate(degrees).
    // In Android `Matrix`, a post-op is applied to the point before the
    // ops already in the matrix, so the net point transform is
    // rotate-then-flip. Aves' render-time transform is flip-then-rotate
    // (horizontal mirror, then `RotatedBox`). Both must move every point
    // to the same place; this test proves it for all 8 codes in
    // y-down (Flutter/Android bitmap) coordinates, where a clockwise
    // quarter turn maps (x, y) -> (-y, x).
    test('Aves port and Kotlin helper move points identically', () {
      // (rotateDegrees, flipH, flipV) per code, transcribed from
      // `ExifOrientation.transformFor` (verified live 2026-12-08).
      const kotlin = <int, (double, bool, bool)>{
        1: (0, false, false),
        2: (0, true, false),
        3: (180, false, false),
        4: (0, false, true),
        5: (270, false, true),
        6: (90, false, false),
        7: (90, false, true),
        8: (270, false, false),
      };
      const probes = <(double, double)>[
        (1, 0),
        (0, 1),
        (1, 1),
        (2, 3),
        (-1, 2),
      ];
      for (var code = 1; code <= 8; code++) {
        final (degrees, flipH, flipV) = kotlin[code]!;
        final aves = ExifOrientation.fromExifCode(code);
        for (final (px, py) in probes) {
          final k = _kotlinPoint(px, py, degrees, flipH, flipV);
          final a = _avesPoint(px, py, aves);
          expect(
            (k.$1 - a.$1).abs() < 1e-9 && (k.$2 - a.$2).abs() < 1e-9,
            isTrue,
            reason:
                'EXIF $code: Kotlin $k != Aves $a for probe ($px, $py)',
          );
        }
      }
    });
  });
}

/// Kotlin net transform: rotate clockwise by [degrees], then mirror
/// horizontally if [flipH], vertically if [flipV]. (y-down coordinates.)
(double, double) _kotlinPoint(
  double x,
  double y,
  double degrees,
  bool flipH,
  bool flipV,
) {
  final radians = degrees * math.pi / 180;
  final c = math.cos(radians);
  final s = math.sin(radians);
  // Clockwise rotation in y-down coordinates: (x, y) -> (c*x - s*y, s*x + c*y)
  // with sin negated vs the math-convention matrix, which cos/sin above
  // already encodes because y points down.
  var rx = c * x - s * y;
  var ry = s * x + c * y;
  if (flipH) rx = -rx;
  if (flipV) ry = -ry;
  return (rx, ry);
}

/// Aves net transform: mirror horizontally if flipped, then rotate
/// clockwise by [orientation.quarterTurns] quarter turns. (y-down coords.)
(double, double) _avesPoint(double x, double y, ExifOrientation orientation) {
  if (orientation.isFlipped) x = -x;
  final turns = orientation.quarterTurns % 4;
  for (var i = 0; i < turns; i++) {
    final nx = -y;
    final ny = x;
    x = nx;
    y = ny;
  }
  return (x, y);
}
