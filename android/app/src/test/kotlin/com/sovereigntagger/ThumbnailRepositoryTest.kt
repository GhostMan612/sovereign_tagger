// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import android.content.ComponentCallbacks2
import android.os.CancellationSignal
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class ThumbnailRepositoryTest {
    private val repository = ThumbnailRepository(RuntimeEnvironment.getApplication())

    @Test
    fun cacheKeySeparatesUriDateModifiedAndSize() {
        val base = ThumbnailRepository.cacheKey("content://media/1", 10L, 512)
        assertEquals(base, ThumbnailRepository.cacheKey("content://media/1", 10L, 512))
        assertNotEquals(base, ThumbnailRepository.cacheKey("content://media/2", 10L, 512))
        assertNotEquals(base, ThumbnailRepository.cacheKey("content://media/1", 11L, 512))
        assertNotEquals(base, ThumbnailRepository.cacheKey("content://media/1", 10L, 256))
    }

    @Test
    fun defaultSizeIs512() {
        assertEquals(512, ThumbnailRepository.defaultSize)
    }

    @Test
    fun trimMemoryShrinksThenClearsTheCache() {
        for (index in 0 until 100) repository.seedCacheForTest("k$index", byteArrayOf(index.toByte()))
        assertEquals(100, repository.cacheEntryCount())
        repository.trimMemory(ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW)
        assertTrue(repository.cacheEntryCount() <= ThumbnailRepository.maxCachedEntries / 4)
        for (index in 0 until 100) repository.seedCacheForTest("u$index", byteArrayOf(index.toByte()))
        repository.trimMemory(ComponentCallbacks2.TRIM_MEMORY_COMPLETE)
        assertEquals(0, repository.cacheEntryCount())
    }

    @Test
    fun canceledSignalReturnsNullBeforeDecoding() {
        val signal = CancellationSignal().apply { cancel() }
        assertNull(repository.photoThumbnail("content://media/external/images/media/1", 512, signal))
        assertNull(repository.artwork("content://media/external/audio/media/1", 512, signal))
    }
}
