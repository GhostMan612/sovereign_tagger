// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import android.content.ComponentCallbacks2
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.provider.MediaStore
import android.util.LruCache
import android.util.Size
import androidx.exifinterface.media.ExifInterface
import java.io.ByteArrayOutputStream

class ThumbnailRepository(private val context: Context) {
    companion object {
        const val defaultSize = 512
        const val maxCachedEntries = 128

        fun cacheKey(uri: String, dateModified: Long, size: Int): String = "$uri|$dateModified|$size"
    }

    private val cache = object : LruCache<String, ByteArray>(maxCachedEntries) {
        override fun sizeOf(key: String, value: ByteArray): Int = 1
    }

    fun photoThumbnail(uriString: String, size: Int = defaultSize, signal: CancellationSignal? = null): ByteArray? =
        thumbnail(uriString, size, signal, artwork = false)

    fun artwork(uriString: String, size: Int = defaultSize, signal: CancellationSignal? = null): ByteArray? =
        thumbnail(uriString, size, signal, artwork = true)

    internal fun orientedPhoto(uri: Uri, maxEdge: Int): Bitmap? =
        decodeSampled(uri, maxEdge)?.let { applyExifRotation(uri, it) }

    fun trimMemory(level: Int) {
        when {
            level >= ComponentCallbacks2.TRIM_MEMORY_COMPLETE ||
                level == ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN -> cache.evictAll()
            level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW -> cache.trimToSize(maxCachedEntries / 4)
            level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_MODERATE -> cache.trimToSize(maxCachedEntries / 2)
        }
    }

    internal fun cacheEntryCount(): Int = cache.size()

    internal fun seedCacheForTest(key: String, value: ByteArray) {
        cache.put(key, value)
    }

    private fun thumbnail(uriString: String, size: Int, signal: CancellationSignal?, artwork: Boolean): ByteArray? {
        val uri = Uri.parse(uriString)
        val edge = if (size in 32..2048) size else defaultSize
        val key = cacheKey(uriString, dateModified(uri), edge)
        cache.get(key)?.let { return it }
        if (signal?.isCanceled == true) return null
        var bitmap: Bitmap? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && uri.scheme == "content") {
            try {
                bitmap = context.contentResolver.loadThumbnail(uri, Size(edge, edge), signal)
            } catch (_: Exception) {
            }
        }
        if (bitmap == null && signal?.isCanceled != true) {
            bitmap = if (artwork) embeddedArtwork(uri, edge) else orientedPhoto(uri, edge)
        }
        if (signal?.isCanceled == true) return null
        val bmp = bitmap ?: return null
        val scaled = scaleDown(bmp, edge)
        val stream = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 88, stream)
        val bytes = stream.toByteArray()
        cache.put(key, bytes)
        return bytes
    }

    private fun dateModified(uri: Uri): Long = try {
        context.contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.DATE_MODIFIED), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) else 0L
        } ?: 0L
    } catch (_: Exception) {
        0L
    }

    private fun scaleDown(bitmap: Bitmap, edge: Int): Bitmap =
        if (bitmap.width > edge * 2 || bitmap.height > edge * 2) {
            val ratio = edge.toFloat() / maxOf(bitmap.width, bitmap.height)
            Bitmap.createScaledBitmap(
                bitmap,
                (bitmap.width * ratio).toInt().coerceAtLeast(1),
                (bitmap.height * ratio).toInt().coerceAtLeast(1),
                true,
            )
        } else {
            bitmap
        }

    private fun decodeSampled(uri: Uri, maxEdge: Int): Bitmap? {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            context.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            var sample = 1
            val longest = maxOf(bounds.outWidth, bounds.outHeight)
            while (longest / (sample * 2) >= maxEdge) sample *= 2
            val opts = BitmapFactory.Options().apply { inSampleSize = sample }
            context.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, opts) }
        } catch (_: Exception) {
            null
        }
    }

    private fun applyExifRotation(uri: Uri, bitmap: Bitmap): Bitmap {
        return try {
            val orientation = context.contentResolver.openInputStream(uri)?.use { input ->
                ExifInterface(input).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
            } ?: ExifInterface.ORIENTATION_NORMAL
            val transform = ExifOrientation.transformFor(orientation) ?: return bitmap
            val matrix = Matrix().apply {
                if (transform.flipH) postScale(-1f, 1f)
                if (transform.flipV) postScale(1f, -1f)
                if (transform.rotateDegrees != 0f) postRotate(transform.rotateDegrees)
            }
            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        } catch (_: Exception) {
            bitmap
        }
    }

    private fun embeddedArtwork(uri: Uri, edge: Int): Bitmap? {
        val retriever = MediaMetadataRetriever()
        return try {
            if (uri.scheme == "content") retriever.setDataSource(context, uri) else retriever.setDataSource(uri.path ?: uri.toString())
            val bytes = retriever.embeddedPicture ?: return null
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            var sample = 1
            while (bounds.outWidth / (sample * 2) >= edge && bounds.outHeight / (sample * 2) >= edge) sample *= 2
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, BitmapFactory.Options().apply { inSampleSize = sample })
        } catch (_: Exception) {
            null
        } finally {
            try { retriever.release() } catch (_: Exception) {}
        }
    }
}
