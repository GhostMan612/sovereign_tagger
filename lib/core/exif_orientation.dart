// BSD 3-Clause License
//
// Copyright (c) 2020, Thibault Deckers
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// 1. Redistributions of source code must retain the above copyright notice, this
//    list of conditions and the following disclaimer.
//
// 2. Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
//
// 3. Neither the name of the copyright holder nor the names of its
//    contributors may be used to endorse or promote products derived from
//    this software without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
// DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
// FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
// DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
// SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
// CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
// OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
// OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// EXIF orientation for the photos grid (B2), adapted from Aves
// (deckerst/aves, BSD-3-Clause, Copyright (c) 2020 Thibault Deckers),
// develop @ a0a34d2c0761b966ae76c22fd912f8ce98ef4244 (checked 2026-12-08).
//
// What was adapted, and from where:
// - The EXIF-code -> (rotationDegrees, isFlipped) model from
//   `android/app/src/main/kotlin/deckers/thibault/aves/metadata/Metadata.kt`
//   (`getRotationDegreesForExifCode`, `isFlippedForExifCode`, `getExifCode`).
// - The render-time transform from
//   `lib/widgets/viewer/visual/raster.dart` ("apply EXIF orientation" block
//   in `_RegionTileState.build`): horizontal-mirror Matrix4, then
//   `RotatedBox` by `rotationDegrees ~/ 90` quarter turns.
// - The `rotationDegrees` / `isFlipped` / `isRotated` vocabulary from
//   `lib/model/entry/entry.dart`.
//
// What was NOT copied: Aves thumbnail fetching, catalogue, MediaStore
// provider, and native code. Tagger keeps its own thumbnail bytes
// (`StorageClient.loadPhotoThumbnail`) and only applies the orientation at
// render time, the way Aves applies it to its tiles.
//
// Why the grid needs this: `StorageBridge.loadPhotoThumbnail` returns the
// MediaStore thumbnail bytes with no explicit EXIF correction (only its
// fallback decode path applies `applyExifRotation`), while the full-photo
// viewer corrects orientation. The grid rendered those bytes as-is, so
// EXIF-rotated photos showed sideways in the grid but upright in the
// viewer. This file gives the grid the same correction, in Aves' shape.
//
// DEVICE GATE (read before merging): `ContentResolver.loadThumbnail` does
// not document whether the provider applies EXIF orientation, so whether
// the grid transform double-corrects on a given device is untested. Verify
// on-device with EXIF 6/8 photos before merge. If the provider already
// orients, drop the grid wrap and correct
// `StorageBridge.loadPhotoThumbnail` instead (apply `applyExifRotation` to
// the MediaStore branch, as `loadPhoto` already does).

import 'package:flutter/widgets.dart';

/// An EXIF orientation expressed the Aves way: a rotation in degrees plus a
/// single flip flag. The flip is always a horizontal mirror; a vertical flip
/// is represented as a horizontal mirror plus 180 degrees of rotation, which
/// is the same net transform (see `test/exif_orientation_test.dart`, which
/// cross-checks every code against Tagger's own `ExifOrientation.kt`).
class ExifOrientation {
  /// Clockwise rotation in degrees: 0, 90, 180, or 270.
  final int rotationDegrees;

  /// Whether the image is mirrored (horizontal mirror after normalizing).
  final bool isFlipped;

  const ExifOrientation({
    required this.rotationDegrees,
    required this.isFlipped,
  });

  /// Identity orientation (EXIF code 1, or any unknown code).
  static const ExifOrientation normal = ExifOrientation(
    rotationDegrees: 0,
    isFlipped: false,
  );

  /// Build from an EXIF orientation code (1-8, `ExifInterface` values).
  /// Unknown codes fall back to identity, matching Aves' `else -> 0` /
  /// `else -> false` branches.
  static ExifOrientation fromExifCode(int code) {
    int rotationDegrees;
    switch (code) {
      case 6: // ORIENTATION_ROTATE_90
      case 7: // ORIENTATION_TRANSVERSE
        rotationDegrees = 90;
        break;
      case 3: // ORIENTATION_ROTATE_180
      case 4: // ORIENTATION_FLIP_VERTICAL
        rotationDegrees = 180;
        break;
      case 5: // ORIENTATION_TRANSPOSE
      case 8: // ORIENTATION_ROTATE_270
        rotationDegrees = 270;
        break;
      default:
        rotationDegrees = 0;
    }
    bool isFlipped;
    switch (code) {
      case 2: // ORIENTATION_FLIP_HORIZONTAL
      case 4: // ORIENTATION_FLIP_VERTICAL
      case 5: // ORIENTATION_TRANSPOSE
      case 7: // ORIENTATION_TRANSVERSE
        isFlipped = true;
        break;
      default:
        isFlipped = false;
    }
    return ExifOrientation(
      rotationDegrees: rotationDegrees,
      isFlipped: isFlipped,
    );
  }

  /// Inverse of [fromExifCode]: the EXIF orientation code (1-8) for this
  /// rotation/flip pair.
  int toExifCode() {
    switch (rotationDegrees) {
      case 90:
        return isFlipped ? 7 : 6;
      case 180:
        return isFlipped ? 4 : 3;
      case 270:
        return isFlipped ? 5 : 8;
      default:
        return isFlipped ? 2 : 1;
    }
  }

  /// Quarter turns for `RotatedBox`: `rotationDegrees ~/ 90`.
  int get quarterTurns => rotationDegrees ~/ 90;

  /// Whether the rotation swaps width and height (odd quarter turns).
  bool get swapsDimensions => quarterTurns % 2 != 0;

  /// Aves' `isRotated`: `rotationDegrees % 180 == 90`.
  bool get isRotated => rotationDegrees % 180 == 90;

  bool get isIdentity => rotationDegrees == 0 && !isFlipped;

  @override
  bool operator ==(Object other) =>
      other is ExifOrientation &&
      other.rotationDegrees == rotationDegrees &&
      other.isFlipped == isFlipped;

  @override
  int get hashCode => Object.hash(rotationDegrees, isFlipped);

  @override
  String toString() =>
      'ExifOrientation(rotationDegrees: $rotationDegrees, isFlipped: $isFlipped)';
}

/// Applies an [ExifOrientation] to [child] at render time, following Aves'
/// `raster.dart`: mirror first (horizontal flip about the child's center),
/// then rotate by [ExifOrientation.quarterTurns] via `RotatedBox`.
///
/// The child is expected to fill its layout box (the photos grid uses square
/// cells with `BoxFit.cover`), so the flip mirror is centered on the box.
/// With unbounded constraints the mirror falls back to `Transform.flip`,
/// which centers the same way without needing a size.
class ExifOriented extends StatelessWidget {
  final ExifOrientation orientation;
  final Widget child;

  const ExifOriented({
    super.key,
    required this.orientation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (orientation.isIdentity) return child;
    Widget oriented = child;
    if (orientation.isFlipped) {
      oriented = LayoutBuilder(
        builder: (context, constraints) {
          final hasSize =
              constraints.maxWidth.isFinite && constraints.maxHeight.isFinite;
          if (!hasSize) {
            return Transform.flip(flipX: true, child: oriented);
          }
          // Mirror about the center of this (pre-rotation) box. Aves
          // swaps w/h here when the quarter turns are odd; that centers the
          // mirror on the post-rotation box and misplaces non-square tiles,
          // so this port centers on the child's own box instead. The two
          // agree for square boxes, which is what the photos grid uses.
          final w = constraints.maxWidth / 2.0;
          final h = constraints.maxHeight / 2.0;
          final flipper = Matrix4.identity()
            ..translateByDouble(w, h, 0, 1)
            ..scaleByDouble(-1.0, 1.0, 1.0, 1.0)
            ..translateByDouble(-w, -h, 0, 1);
          return Transform(transform: flipper, child: oriented);
        },
      );
    }
    if (orientation.quarterTurns != 0) {
      oriented = RotatedBox(
        quarterTurns: orientation.quarterTurns,
        child: oriented,
      );
    }
    return oriented;
  }
}
