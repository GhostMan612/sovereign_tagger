// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import androidx.exifinterface.media.ExifInterface

internal data class ExifTransform(val rotateDegrees: Float, val flipH: Boolean, val flipV: Boolean)

internal object ExifOrientation {
    fun transformFor(orientation: Int): ExifTransform? = when (orientation) {
        ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> ExifTransform(0f, true, false)
        ExifInterface.ORIENTATION_ROTATE_180 -> ExifTransform(180f, false, false)
        ExifInterface.ORIENTATION_FLIP_VERTICAL -> ExifTransform(0f, false, true)
        ExifInterface.ORIENTATION_TRANSPOSE -> ExifTransform(270f, true, false)
        ExifInterface.ORIENTATION_ROTATE_90 -> ExifTransform(90f, false, false)
        ExifInterface.ORIENTATION_TRANSVERSE -> ExifTransform(90f, true, false)
        ExifInterface.ORIENTATION_ROTATE_270 -> ExifTransform(270f, false, false)
        else -> null
    }
}
