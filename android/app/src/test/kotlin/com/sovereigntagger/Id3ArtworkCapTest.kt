// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class Id3ArtworkCapTest {
    @Test fun smallArtworkNeedsNoCap() {
        assertFalse(Id3Tagger.artworkNeedsCap(ByteArray(1024), 800, 600))
    }

    @Test fun atCapBoundaryNeedsNoCap() {
        assertFalse(Id3Tagger.artworkNeedsCap(ByteArray(300 * 1024), 1000, 1000))
    }

    @Test fun overByteCapNeedsCap() {
        assertTrue(Id3Tagger.artworkNeedsCap(ByteArray(300 * 1024 + 1), 800, 600))
    }

    @Test fun overDimensionCapNeedsCap() {
        assertTrue(Id3Tagger.artworkNeedsCap(ByteArray(1024), 1001, 600))
        assertTrue(Id3Tagger.artworkNeedsCap(ByteArray(1024), 600, 1001))
    }

    @Test fun unknownDimensionsFallBackToByteCheck() {
        assertFalse(Id3Tagger.artworkNeedsCap(ByteArray(1024), 0, 0))
        assertTrue(Id3Tagger.artworkNeedsCap(ByteArray(400 * 1024), 0, 0))
    }

    @Test fun cappedDimensionsKeepSmallImages() {
        assertEquals(Pair(800, 600), Id3Tagger.cappedArtworkDimensions(800, 600))
        assertEquals(Pair(1000, 1000), Id3Tagger.cappedArtworkDimensions(1000, 1000))
    }

    @Test fun cappedDimensionsScaleLongEdgeTo1000() {
        assertEquals(Pair(1000, 750), Id3Tagger.cappedArtworkDimensions(4000, 3000))
        assertEquals(Pair(750, 1000), Id3Tagger.cappedArtworkDimensions(3000, 4000))
        assertEquals(Pair(1000, 250), Id3Tagger.cappedArtworkDimensions(4000, 1000))
        assertEquals(Pair(1000, 1000), Id3Tagger.cappedArtworkDimensions(2000, 2000))
    }

    @Test fun cappedDimensionsPassThroughUnknown() {
        assertEquals(Pair(0, 0), Id3Tagger.cappedArtworkDimensions(0, 0))
    }

    @Test fun sampleSizeIsOneWithinCap() {
        assertEquals(1, Id3Tagger.artworkSampleSize(1000, 1000))
        assertEquals(1, Id3Tagger.artworkSampleSize(800, 600))
    }

    @Test fun sampleSizeHalvesPastCap() {
        assertEquals(2, Id3Tagger.artworkSampleSize(1001, 500))
        assertEquals(4, Id3Tagger.artworkSampleSize(4000, 3000))
        assertEquals(8, Id3Tagger.artworkSampleSize(8000, 8000))
    }

    @Test fun jpegQualityLadderStartsAt85AndDescends() {
        val qualities = Id3Tagger.artworkJpegQualities
        assertEquals(85, qualities.first())
        assertEquals(40, qualities.last())
        for (i in 1 until qualities.size) {
            assertTrue(qualities[i] < qualities[i - 1])
            assertTrue(qualities[i] in 1..100)
        }
    }
}
