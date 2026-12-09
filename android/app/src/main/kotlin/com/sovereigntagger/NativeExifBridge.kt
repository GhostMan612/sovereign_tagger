// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// NativeExifBridge — EXIF metadata read/write (Kotlin side).
//
// Direct port of `NativeExifPlugin` from cloudacy/native_exif
// (https://github.com/cloudacy/native_exif), HEAD
// 0d644b86e85ac84d02bfb2a435a09bb4a9eddb89 (v0.8.0, 2026-05-08),
// android/src/main/kotlin/com/cloudacy/native_exif/NativeExifPlugin.kt
// (261 lines). MIT License, Copyright (c) 2021 cloudacy OG — notice
// kept in full below, per the MIT condition. See LICENSES.md §2
// (native_exif row) and §4.6.
//
// Adaptations from upstream (all deliberate, behaviour-preserving):
// - FlutterPlugin stripped: Tagger has no plugin-registrant flow.
//   This class is a plain MethodCallHandler, registered directly in
//   MainActivity.configureFlutterEngine on channel
//   `com.sovereign.tagger/native_exif` (cf. the ID3_CHANNEL block).
//   No onAttachedToEngine / onDetachedFromEngine.
// - `androidx.exifinterface:exifinterface:1.4.2` added to
//   android/app/build.gradle — the exact version upstream pins.
// - The read/write cores are factored into `internal` helpers
//   (`readAttribute`, `readAttributes`, `setAttributes`) so the JVM
//   unit test (android/app/src/test/.../NativeExifBridgeTest.kt) can
//   exercise them without Flutter classes, following the Id3Tagger /
//   Id3ArtworkCapTest precedent. `onMethodCall` is thin delegation
//   with the same method names, argument shapes and error codes
//   (BAD_ARGUMENTS / NOT_FOUND / EXCEPTION) as upstream.
// - The iOS Swift side of the plugin was NOT copied: Tagger is
//   Android-only.
// - Runs on the platform thread, as upstream does (no runAsync wrap):
//   EXIF APP1 segment I/O on one image is small; the ID3 channel's
//   runAsync pattern does not compose with a MethodCallHandler that
//   answers via Result directly.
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

package com.sovereigntagger

import androidx.exifinterface.media.ExifInterface
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlin.math.absoluteValue

/** EXIF read/write bridge, ported from cloudacy/native_exif (MIT). */
class NativeExifBridge : MethodCallHandler {
  private var classId = 0

  private var interfaces = mutableMapOf<Int, ExifInterface>()

  /** Single-tag read. GPS latitude/longitude come back as absolute-value doubles. */
  internal fun readAttribute(exif: ExifInterface, tag: String): Any? {
    if (tag == ExifInterface.TAG_GPS_LATITUDE) {
      return exif.latLong?.get(0)?.absoluteValue
    } else if (tag == ExifInterface.TAG_GPS_LONGITUDE) {
      return exif.latLong?.get(1)?.absoluteValue
    } else {
      return exif.getAttribute(tag)
    }
  }

  /// As all relevant fields are private for the exif interface, we have to list all common tags here. To be extended..
  internal fun readAttributes(exif: ExifInterface): Map<String, Any> {
    val tags = arrayOf(
      ExifInterface.TAG_ARTIST,
      ExifInterface.TAG_APERTURE_VALUE,
      ExifInterface.TAG_CUSTOM_RENDERED,
      ExifInterface.TAG_DATETIME,
      ExifInterface.TAG_DATETIME_DIGITIZED,
      ExifInterface.TAG_DATETIME_ORIGINAL,
      ExifInterface.TAG_DIGITAL_ZOOM_RATIO,
      ExifInterface.TAG_EXPOSURE_TIME,
      ExifInterface.TAG_EXPOSURE_PROGRAM,
      ExifInterface.TAG_F_NUMBER,
      ExifInterface.TAG_FLASH,
      ExifInterface.TAG_FOCAL_LENGTH,
      ExifInterface.TAG_GPS_ALTITUDE,
      ExifInterface.TAG_GPS_ALTITUDE_REF,
      ExifInterface.TAG_GPS_DATESTAMP,
      ExifInterface.TAG_GPS_IMG_DIRECTION,
      ExifInterface.TAG_GPS_IMG_DIRECTION_REF,
      ExifInterface.TAG_GPS_LATITUDE_REF,
      ExifInterface.TAG_GPS_LONGITUDE_REF,
      ExifInterface.TAG_GPS_PROCESSING_METHOD,
      ExifInterface.TAG_GPS_TIMESTAMP,
      ExifInterface.TAG_IMAGE_LENGTH,
      ExifInterface.TAG_IMAGE_UNIQUE_ID,
      ExifInterface.TAG_IMAGE_WIDTH,
      ExifInterface.TAG_ISO_SPEED_RATINGS,
      ExifInterface.TAG_MAKE,
      ExifInterface.TAG_MODEL,
      ExifInterface.TAG_ORIENTATION,
      ExifInterface.TAG_SOFTWARE,
      ExifInterface.TAG_SUBSEC_TIME,
      ExifInterface.TAG_SUBSEC_TIME_ORIGINAL,
      ExifInterface.TAG_SUBSEC_TIME_DIGITIZED,
      ExifInterface.TAG_USER_COMMENT,
      ExifInterface.TAG_WHITE_BALANCE
    )

    val attributeMap = HashMap<String, Any>()

    for (tag in tags)
      exif.getAttribute(tag)?.let { attributeMap[tag] = it }

    val latLong = exif.latLong
    if (latLong != null) {
      attributeMap[ExifInterface.TAG_GPS_LATITUDE] = latLong[0].absoluteValue
      attributeMap[ExifInterface.TAG_GPS_LONGITUDE] = latLong[1].absoluteValue
    }

    return attributeMap
  }

  internal fun setAttributes(exif: ExifInterface, values: Map<String, Any>) {
    if (
      values.containsKey(ExifInterface.TAG_GPS_LATITUDE) ||
      values.containsKey(ExifInterface.TAG_GPS_LONGITUDE)
    ) {
      var lat = values[ExifInterface.TAG_GPS_LATITUDE] ?: exif.latLong?.get(0)
      var long = values[ExifInterface.TAG_GPS_LONGITUDE] ?: exif.latLong?.get(1)
      if (lat is String) {
        lat = lat.toDouble()
      } else if (lat !is Double) {
        throw NumberFormatException("Invalid " + ExifInterface.TAG_GPS_LATITUDE + " value given. Must be of type Double or String.")
      }
      if (long is String) {
        long = long.toDouble()
      } else if (long !is Double) {
        throw NumberFormatException("Invalid " + ExifInterface.TAG_GPS_LONGITUDE + " value given. Must be of type Double or String.")
      }

      exif.setLatLong(lat, long)
    }

    for (value in values) {
      if (value.key == ExifInterface.TAG_GPS_LATITUDE || value.key == ExifInterface.TAG_GPS_LONGITUDE) {
        continue
      }

      exif.setAttribute(value.key, value.value as String)
    }
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
    try {
      when (call.method) {
        "initPath" -> {
          val exif = ExifInterface(call.arguments as String)
          val id = classId++
          interfaces[id] = exif

          result.success(id)
        }
        "getAttribute" -> {
          val id = call.argument<Int>("id")
          val tag = call.argument<String>("tag")

          if (id == null || tag == null) {
            result.error(
              "BAD_ARGUMENTS",
              "Bad arguments were given to this method.",
              null
            )
            return
          }

          val exif = interfaces[id]

          if (exif == null) {
            result.error(
              "NOT_FOUND",
              "Exif with given id was not found in memory",
              null
            )
            return
          }

          result.success(readAttribute(exif, tag))
        }
        "getAttributes" -> {
          val id = call.argument<Int>("id")

          if (id == null) {
            result.error(
              "BAD_ARGUMENTS",
              "Bad arguments were given to this method.",
              null
            )
            return
          }

          val exif = interfaces[id]

          if (exif == null) {
            result.error(
              "NOT_FOUND",
              "Exif with given id was not found in memory",
              null
            )
            return
          }

          result.success(readAttributes(exif))
        }
        "setAttribute" -> {
          val id = call.argument<Int>("id")
          val tag = call.argument<String>("tag")
          val value = call.argument<String>("value")

          if (id == null || tag == null || value == null) {
            result.error(
              "BAD_ARGUMENTS",
              "Bad arguments were given to this method.",
              null
            )
            return
          }

          val exif = interfaces[id]

          if (exif == null) {
            result.error(
              "NOT_FOUND",
              "Exif with given id was not found in memory",
              null
            )
            return
          }

          setAttributes(exif, mapOf<String, Any>(tag to value))
          exif.saveAttributes()

          result.success(null)
        }
        "setAttributes" -> {
          val id = call.argument<Int>("id")
          val values = call.argument<Map<String, Any>>("values")

          if (id == null || values == null) {
            result.error(
              "BAD_ARGUMENTS",
              "Bad arguments were given to this method.",
              null
            )
            return
          }

          val exif = interfaces[id]

          if (exif == null) {
            result.error(
              "NOT_FOUND",
              "Exif with given id was not found in memory",
              null
            )
            return
          }

          setAttributes(exif, values)
          exif.saveAttributes()

          result.success(null)
        }
        "close" -> {
          val id = call.argument<Int>("id")

          if (id == null) {
            result.error(
              "BAD_ARGUMENTS",
              "Bad arguments were given to this method.",
              null
            )
            return
          }

          interfaces.remove(id)

          result.success(null)
        }
        else -> {
          result.notImplemented()
        }
      }
    } catch (e: Exception) {
      result.error("EXCEPTION", e.message, null)
    }
  }
}
