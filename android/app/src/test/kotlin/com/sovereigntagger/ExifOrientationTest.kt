// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ExifOrientationTest {
    @Test fun allEightOrientationsMapToExpectedTransforms() {
        assertNull(ExifOrientation.transformFor(1))
        assertEquals(ExifTransform(0f, true, false), ExifOrientation.transformFor(2))
        assertEquals(ExifTransform(180f, false, false), ExifOrientation.transformFor(3))
        assertEquals(ExifTransform(0f, false, true), ExifOrientation.transformFor(4))
        assertEquals(ExifTransform(270f, true, false), ExifOrientation.transformFor(5))
        assertEquals(ExifTransform(90f, false, false), ExifOrientation.transformFor(6))
        assertEquals(ExifTransform(90f, true, false), ExifOrientation.transformFor(7))
        assertEquals(ExifTransform(270f, false, false), ExifOrientation.transformFor(8))
    }

    @Test fun unknownOrientationsAreIdentity() {
        assertNull(ExifOrientation.transformFor(0))
        assertNull(ExifOrientation.transformFor(9))
    }

    @Test fun netTransformMatchesExifSpecForAllEightOrientations() {
        val expected = mapOf(
            1 to floatArrayOf(1f, 0f, 0f, 1f),
            2 to floatArrayOf(-1f, 0f, 0f, 1f),
            3 to floatArrayOf(-1f, 0f, 0f, -1f),
            4 to floatArrayOf(1f, 0f, 0f, -1f),
            5 to floatArrayOf(0f, 1f, 1f, 0f),
            6 to floatArrayOf(0f, -1f, 1f, 0f),
            7 to floatArrayOf(0f, -1f, -1f, 0f),
            8 to floatArrayOf(0f, 1f, -1f, 0f),
        )
        for ((orientation, want) in expected) {
            val got = netMatrix(ExifOrientation.transformFor(orientation))
            for (i in want.indices) {
                assertEquals("orientation $orientation element $i", want[i], got[i], 0.00001f)
            }
        }
    }

    private fun netMatrix(transform: ExifTransform?): FloatArray {
        if (transform == null) return floatArrayOf(1f, 0f, 0f, 1f)
        val (c, s) = when (transform.rotateDegrees) {
            90f -> 0f to 1f
            180f -> -1f to 0f
            270f -> 0f to -1f
            else -> 1f to 0f
        }
        val sh = if (transform.flipH) -1f else 1f
        val sv = if (transform.flipV) -1f else 1f
        // The renderer applies the flip first and the rotation after it: R * F.
        return floatArrayOf(c * sh, -s * sv, s * sh, c * sv)
    }
}
