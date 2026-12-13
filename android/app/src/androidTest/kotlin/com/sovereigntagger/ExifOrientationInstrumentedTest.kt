// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import android.graphics.Bitmap
import android.graphics.Color
import android.net.Uri
import androidx.exifinterface.media.ExifInterface
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ExifOrientationInstrumentedTest {
    private val width = 32
    private val height = 16

    @Test
    fun orientedPhotoMatchesExifSpecForAllCodes() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val repository = ThumbnailRepository(context)
        for (code in 1..8) {
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            bitmap.eraseColor(Color.WHITE)
            for (y in 0 until 6) for (x in 0 until 6) bitmap.setPixel(x, y, Color.RED)
            val file = File(context.cacheDir, "exif-orient-$code.jpg")
            file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.JPEG, 95, it) }
            ExifInterface(file.absolutePath).apply {
                setAttribute(ExifInterface.TAG_ORIENTATION, code.toString())
                saveAttributes()
            }
            val out = repository.orientedPhoto(Uri.fromFile(file), 64)!!
            val swapped = code in 5..8
            assertEquals("code $code width", if (swapped) height else width, out.width)
            assertEquals("code $code height", if (swapped) width else height, out.height)
            var sumX = 0
            var sumY = 0
            var count = 0
            for (y in 0 until out.height) {
                for (x in 0 until out.width) {
                    val pixel = out.getPixel(x, y)
                    if (Color.red(pixel) > 160 && Color.green(pixel) < 110 && Color.blue(pixel) < 110) {
                        sumX += x
                        sumY += y
                        count++
                    }
                }
            }
            val cx = sumX.toDouble() / count
            val cy = sumY.toDouble() / count
            val right = cx > out.width / 2.0
            val bottom = cy > out.height / 2.0
            val observed = when {
                !right && !bottom -> "TL"
                right && !bottom -> "TR"
                right && bottom -> "BR"
                else -> "BL"
            }
            val expected = mapOf(1 to "TL", 2 to "TR", 3 to "BR", 4 to "BL", 5 to "TL", 6 to "TR", 7 to "BR", 8 to "BL")[code]
            assertEquals("code $code marker corner", expected, observed)
        }
    }
}
