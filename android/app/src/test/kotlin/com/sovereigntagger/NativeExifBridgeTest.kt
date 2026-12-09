// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// NativeExifBridge JVM unit tests — real EXIF read/write round-trip
// on test/fixtures/exif-sample.jpg (Make=Sovereign, Model=TaggerTest,
// Orientation=6, DateTimeOriginal=2026:01:15 10:30:00, GPS 44.95 N /
// 93.09 W) through the bridge's `internal` helpers, following the
// Id3Tagger / Id3ArtworkCapTest precedent. No Android SDK, no device,
// no Flutter classes: the channel dispatch in onMethodCall (argument
// extraction, BAD_ARGUMENTS / NOT_FOUND codes) is thin delegation
// mirroring upstream, and its method/argument contract is pinned
// Dart-side by test/native_exif_test.dart. Runs on CI Gradle
// (testDebugUnitTest).

package com.sovereigntagger

import androidx.exifinterface.media.ExifInterface
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

// Robolectric: ExifInterface needs working android.util.Log (static
// initializer) and android.util.Pair (setAttribute path). SDK 35: CI runs
// Java 17 and Robolectric on SDK 36 requires Java 21; nothing under test
// needs API 36 behaviour (pure-Java EXIF parsing + Log/Pair shadows).
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class NativeExifBridgeTest {
    private val bridge = NativeExifBridge()

    /** Fresh writable copy of the fixture; the bridge writes back into it. */
    private fun freshFixture(): File {
        val stream = javaClass.classLoader!!.getResourceAsStream("exif-sample.jpg")
            ?: error("exif-sample.jpg missing from test resources")
        val tmp = File.createTempFile("exif-sample", ".jpg")
        tmp.deleteOnExit()
        stream.use { input -> tmp.outputStream().use { output -> input.copyTo(output) } }
        return tmp
    }

    @Test fun readAttributeReturnsStringTags() {
        val exif = ExifInterface(freshFixture().absolutePath)
        assertEquals("Sovereign", bridge.readAttribute(exif, ExifInterface.TAG_MAKE))
        assertEquals("TaggerTest", bridge.readAttribute(exif, ExifInterface.TAG_MODEL))
        assertEquals("2026:01:15 10:30:00", bridge.readAttribute(exif, ExifInterface.TAG_DATETIME_ORIGINAL))
        assertEquals("6", bridge.readAttribute(exif, ExifInterface.TAG_ORIENTATION))
    }

    @Test fun readAttributeReturnsNullForMissingTag() {
        val exif = ExifInterface(freshFixture().absolutePath)
        assertNull(bridge.readAttribute(exif, ExifInterface.TAG_ARTIST))
    }

    @Test fun readAttributeReturnsAbsoluteDoubleForGpsTags() {
        val exif = ExifInterface(freshFixture().absolutePath)
        assertEquals(44.95, bridge.readAttribute(exif, ExifInterface.TAG_GPS_LATITUDE) as Double, 0.00001)
        assertEquals(93.09, bridge.readAttribute(exif, ExifInterface.TAG_GPS_LONGITUDE) as Double, 0.00001)
    }

    @Test fun readAttributesSweepsKnownTagsAndGps() {
        val exif = ExifInterface(freshFixture().absolutePath)
        val attrs = bridge.readAttributes(exif)
        assertEquals("Sovereign", attrs[ExifInterface.TAG_MAKE])
        assertEquals("TaggerTest", attrs[ExifInterface.TAG_MODEL])
        assertEquals("2026:01:15 10:30:00", attrs[ExifInterface.TAG_DATETIME_ORIGINAL])
        assertEquals("6", attrs[ExifInterface.TAG_ORIENTATION])
        assertEquals("N", attrs[ExifInterface.TAG_GPS_LATITUDE_REF])
        assertEquals("W", attrs[ExifInterface.TAG_GPS_LONGITUDE_REF])
        assertEquals(44.95, attrs[ExifInterface.TAG_GPS_LATITUDE] as Double, 0.00001)
        assertEquals(93.09, attrs[ExifInterface.TAG_GPS_LONGITUDE] as Double, 0.00001)
        // Absent tags are omitted, never null-valued.
        assertTrue(!attrs.containsKey(ExifInterface.TAG_ARTIST))
    }

    @Test fun setAttributesWritesStringTagAndPersists() {
        val file = freshFixture()
        val exif = ExifInterface(file.absolutePath)
        bridge.setAttributes(exif, mapOf(ExifInterface.TAG_USER_COMMENT to "hello"))
        exif.saveAttributes()

        val reread = ExifInterface(file.absolutePath)
        assertEquals("hello", reread.getAttribute(ExifInterface.TAG_USER_COMMENT))
        // Untouched tags survive the rewrite.
        assertEquals("Sovereign", reread.getAttribute(ExifInterface.TAG_MAKE))
    }

    @Test fun setAttributesWritesGpsDoublesAndPersistsWithSign() {
        val file = freshFixture()
        val exif = ExifInterface(file.absolutePath)
        bridge.setAttributes(
            exif,
            mapOf(
                ExifInterface.TAG_GPS_LATITUDE to 10.5,
                ExifInterface.TAG_GPS_LONGITUDE to -20.25,
            )
        )
        exif.saveAttributes()

        val reread = ExifInterface(file.absolutePath)
        val latLong = reread.latLong!!
        assertEquals(10.5, latLong[0], 0.00001)
        assertEquals(-20.25, latLong[1], 0.00001)
        assertEquals("N", reread.getAttribute(ExifInterface.TAG_GPS_LATITUDE_REF))
        assertEquals("W", reread.getAttribute(ExifInterface.TAG_GPS_LONGITUDE_REF))
    }

    @Test fun setAttributesCoercesGpsStringsToDoubles() {
        val file = freshFixture()
        val exif = ExifInterface(file.absolutePath)
        bridge.setAttributes(
            exif,
            mapOf(
                ExifInterface.TAG_GPS_LATITUDE to "11.5",
                ExifInterface.TAG_GPS_LONGITUDE to "22.5",
            )
        )
        exif.saveAttributes()

        val reread = ExifInterface(file.absolutePath)
        val latLong = reread.latLong!!
        assertEquals(11.5, latLong[0], 0.00001)
        assertEquals(22.5, latLong[1], 0.00001)
    }

    @Test fun setAttributesWithOnlyLatitudeKeepsExistingLongitude() {
        val file = freshFixture()
        val exif = ExifInterface(file.absolutePath)
        bridge.setAttributes(exif, mapOf(ExifInterface.TAG_GPS_LATITUDE to 1.0))
        exif.saveAttributes()

        val reread = ExifInterface(file.absolutePath)
        val latLong = reread.latLong!!
        assertEquals(1.0, latLong[0], 0.00001)
        assertEquals(-93.09, latLong[1], 0.00001)
    }

    @Test fun setAttributesRejectsNonNumericGpsValue() {
        val exif = ExifInterface(freshFixture().absolutePath)
        try {
            bridge.setAttributes(exif, mapOf(ExifInterface.TAG_GPS_LATITUDE to 44))
            fail("expected NumberFormatException for Int GPS value")
        } catch (e: NumberFormatException) {
            assertTrue(e.message!!.contains(ExifInterface.TAG_GPS_LATITUDE))
        }
    }

    @Test fun setAttributesRejectsNonStringTagValue() {
        val exif = ExifInterface(freshFixture().absolutePath)
        try {
            bridge.setAttributes(exif, mapOf(ExifInterface.TAG_USER_COMMENT to 42))
            fail("expected ClassCastException for Int tag value")
        } catch (e: ClassCastException) {
            // Upstream casts every non-GPS value to String.
        }
    }
}
