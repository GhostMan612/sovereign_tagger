// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.security.MessageDigest

class Id3PcmInvarianceTest {
    private fun wav(samples: ShortArray): ByteArray {
        val data = ByteBuffer.allocate(samples.size * 2).order(ByteOrder.LITTLE_ENDIAN)
        samples.forEach { data.putShort(it) }
        val payload = data.array()
        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        header.put("RIFF".toByteArray(Charsets.US_ASCII))
        header.putInt(36 + payload.size)
        header.put("WAVE".toByteArray(Charsets.US_ASCII))
        header.put("fmt ".toByteArray(Charsets.US_ASCII))
        header.putInt(16)
        header.putShort(1)
        header.putShort(1)
        header.putInt(8000)
        header.putInt(16000)
        header.putShort(2)
        header.putShort(16)
        header.put("data".toByteArray(Charsets.US_ASCII))
        header.putInt(payload.size)
        return header.array() + payload
    }

    private fun pcm(file: File): ByteArray {
        val bytes = file.readBytes()
        var offset = 12
        while (offset + 8 <= bytes.size) {
            val id = String(bytes, offset, 4, Charsets.US_ASCII)
            val size = ByteBuffer.wrap(bytes, offset + 4, 4).order(ByteOrder.LITTLE_ENDIAN).int
            if (id == "data") return bytes.copyOfRange(offset + 8, offset + 8 + size)
            offset += 8 + size + (size and 1)
        }
        error("no data chunk in " + file)
    }

    private fun md5(bytes: ByteArray): String =
        MessageDigest.getInstance("MD5").digest(bytes).joinToString("") { "%02x".format(it) }

    @Test
    fun tagWriteLeavesPcmByteIdentical() {
        val file = File.createTempFile("pcm-invariance", ".wav")
        try {
            val samples = ShortArray(4000) { (((it * 37) % 1000) - 500).toShort() }
            file.writeBytes(wav(samples))
            val before = md5(pcm(file))
            val status = Id3Tagger.writeTags(
                file.path,
                mapOf("TITLE" to "SAMPLE ANCESTOR A", "ARTIST" to "SAMPLE", "GENRE" to "Test"),
            )
            assertEquals(Id3Tagger.WRITE_OK, status)
            assertEquals(before, md5(pcm(file)))
        } finally {
            file.delete()
        }
    }
}
