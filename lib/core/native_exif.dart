// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// native_exif — EXIF metadata read/write bridge (Dart side).
//
// Direct port of `Exif` / `ExifLatLong` from cloudacy/native_exif
// (https://github.com/cloudacy/native_exif), HEAD
// 0d644b86e85ac84d02bfb2a435a09bb4a9eddb89 (v0.8.0, 2026-05-08),
// lib/native_exif.dart (129 lines). MIT License, Copyright (c) 2021
// cloudacy OG — notice kept in full below, per the MIT condition.
// See LICENSES.md §2 (native_exif row) and §4.6.
//
// Adaptations from upstream (all deliberate, behaviour-preserving):
// - Channel renamed `native_exif` -> `com.sovereign.tagger/native_exif`
//   (Tagger channel convention, cf. `com.sovereign.tagger/id3` in
//   lib/core/tag_io.dart). The Kotlin side
//   (android/app/src/main/kotlin/com/sovereigntagger/NativeExifBridge.kt)
//   uses the same name.
// - `package:intl` dependency REMOVED: Tagger's pubspec has no intl, and
//   upstream only used it for `DateFormat("yyyy:MM:dd HH:mm:ss")` in
//   `getOriginalDate()`. That parse is hand-rolled here
//   (`_parseExifDateTime`) with identical accept/reject behaviour
//   (well-formed EXIF datetime -> DateTime, anything else -> null).
// - The iOS Swift side of the plugin was NOT copied: Tagger is
//   Android-only. No iOS code, no plugin registrant flow; the Kotlin
//   handler is registered directly in MainActivity.configureFlutterEngine
//   like the ID3 channel.
//
// MIT License
//
// Copyright (c) 2021 cloudacy OG
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import 'dart:async';

import 'package:flutter/services.dart';

class ExifLatLong {
  final double latitude;
  final double longitude;

  const ExifLatLong({
    required this.latitude,
    required this.longitude,
  });

  @override
  String toString() => 'ExifLatLong(lat: $latitude, long: $longitude)';
}

class Exif {
  static const MethodChannel _channel =
      MethodChannel('com.sovereign.tagger/native_exif');

  final int _id;
  bool active = true;

  Exif(int id) : _id = id;

  /// Parse the exif metadata from an image located at [path].
  static Future<Exif> fromPath(String path) async {
    final int id = await _channel.invokeMethod('initPath', path);

    return Exif(id);
  }

  /// Get an Exif attribute from the interface. Can be one of the Exif constants
  /// See https://exiftool.org/TagNames/EXIF.html for all available tags.
  /// Returns `null` when the given [tag] was not found.
  Future<T?> getAttribute<T>(String tag) async {
    if (active == false) {
      throw StateError('Exif interface is already closed.');
    }

    final T? result = await _channel.invokeMethod<T>('getAttribute', {
      'id': _id,
      'tag': tag,
    });

    return result;
  }

  Future<Map<String, Object>?> getAttributes() async {
    if (active == false) {
      throw StateError('Exif interface is already closed.');
    }

    final result = await _channel.invokeMethod<Map>('getAttributes', {
      'id': _id,
    });

    if (result != null) {
      return Map<String, Object>.from(result);
    }

    return null;
  }

  /// Write one attribute. [value] must be a String at runtime (the Kotlin
  /// side casts it); GPSLatitude / GPSLongitude additionally accept a
  /// double via [writeAttributes].
  Future<void> writeAttribute(String tag, Object value) async {
    if (active == false) {
      throw StateError('Exif interface is already closed.');
    }

    await _channel.invokeMethod('setAttribute', {
      'id': _id,
      'tag': tag,
      'value': value,
    });
  }

  Future<void> writeAttributes(Map<String, Object> values) async {
    if (active == false) {
      throw StateError('Exif interface is already closed.');
    }

    await _channel.invokeMethod('setAttributes', {
      'id': _id,
      'values': values,
    });
  }

  /// Convenient function to read out the "DateTimeOriginal" tag from the interface.
  /// Returns `null` when no date tag was found in the image metadata.
  Future<DateTime?> getOriginalDate() async {
    final dateString = await getAttribute<String>('DateTimeOriginal');

    if (dateString == null) {
      return null;
    }

    return _parseExifDateTime(dateString);
  }

  /// Parse an EXIF datetime (`yyyy:MM:dd HH:mm:ss`) without `package:intl`
  /// (Tagger has no intl dependency; upstream used DateFormat for this one
  /// call). Returns null for anything malformed or impossible, matching
  /// upstream's try/catch -> null behaviour. Dart's DateTime constructor
  /// normalises out-of-range components instead of throwing, so the
  /// round-trip check below rejects impossible values (month 13, Feb 30,
  /// hour 25, ...) that DateFormat.parse would refuse.
  static DateTime? _parseExifDateTime(String value) {
    final match = RegExp(
      r'^(\d{4}):(\d{2}):(\d{2}) (\d{2}):(\d{2}):(\d{2})$',
    ).firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    final parsed = DateTime(year, month, day, hour, minute, second);
    if (parsed.year != year ||
        parsed.month != month ||
        parsed.day != day ||
        parsed.hour != hour ||
        parsed.minute != minute ||
        parsed.second != second) {
      return null;
    }
    return parsed;
  }

  Future<ExifLatLong?> getLatLong() async {
    final attributes = await getAttributes();
    if (attributes == null) return null;

    final latitude = attributes['GPSLatitude'];
    final latitudeRef = attributes['GPSLatitudeRef'];
    final longitude = attributes['GPSLongitude'];
    final longitudeRef = attributes['GPSLongitudeRef'];
    if (latitude is! double || latitudeRef is! String || longitude is! double || longitudeRef is! String) {
      return null;
    }

    return ExifLatLong(
      latitude: latitude * (latitudeRef == 'S' ? -1 : 1),
      longitude: longitude * (longitudeRef == 'W' ? -1 : 1),
    );
  }

  /// Close the exif interface to keep memory clean
  Future<void> close() async {
    await _channel.invokeMethod('close', {'id': _id});
    active = false;
  }
}
