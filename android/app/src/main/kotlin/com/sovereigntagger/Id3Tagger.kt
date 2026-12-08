// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// Kid3 REA pass-2 additions (track3-kid3.md P2): ID3v2 version
// preservation + configurable default version.
//
// Preservation: an existing ID3v2 tag keeps its major version across a
// write. jaudiotagger already returns the existing tag object as-is from
// tagOrCreateAndSetDefault, so a v2.3 tag stays v2.3 and a v2.4 tag stays
// v2.4; writeTags now makes that explicit — it detects the existing
// version (id3v2VersionOf) and only consults the configured default when
// no ID3v2 tag exists yet, i.e. when MP3File.createDefaultTag() runs
// (which reads TagOptionSingleton, cf. jaudiotagger Issue429). The
// resolved version is exposed to Dart as the ID3V2_VERSION read key.
// No Kid3 C++ was copied: the rule is re-implemented against the
// jaudiotagger API (TagOptionSingleton.setID3V2Version / ID3V2Version).
//
// Default version: proposed 3 (v2.3 — matches Kid3's
// m_id3v2Version(ID3v2_3_0) and jaudiotagger's own default). The default
// version is Glenn's call; change it with setDefaultId3v2Version (3 or
// 4). TagOptionSingleton is process-global mutable state; the setter only
// ever writes the configured default, so concurrent writes cannot
// interleave different values. No GGUF paths are touched here.

package com.sovereigntagger

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.util.Base64
import android.util.Log
import org.jaudiotagger.audio.AudioFileIO
import org.jaudiotagger.audio.flac.metadatablock.MetadataBlockDataPicture
import org.jaudiotagger.tag.FieldKey
import org.jaudiotagger.tag.Tag
import org.jaudiotagger.tag.TagField
import org.jaudiotagger.tag.TagOptionSingleton
import org.jaudiotagger.tag.flac.FlacTag
import org.jaudiotagger.tag.id3.AbstractID3v2Frame
import org.jaudiotagger.tag.id3.AbstractID3v2Tag
import org.jaudiotagger.tag.id3.ID3v22Tag
import org.jaudiotagger.tag.id3.ID3v23Frame
import org.jaudiotagger.tag.id3.ID3v23Tag
import org.jaudiotagger.tag.id3.ID3v24Frame
import org.jaudiotagger.tag.id3.ID3v24Tag
import org.jaudiotagger.tag.id3.framebody.FrameBodyTXXX
import org.jaudiotagger.tag.images.ArtworkFactory
import org.jaudiotagger.tag.reference.ID3V2Version
import org.jaudiotagger.tag.reference.PictureTypes
import org.jaudiotagger.tag.vorbiscomment.VorbisCommentFieldKey
import org.jaudiotagger.tag.vorbiscomment.VorbisCommentTag
import java.io.ByteArrayOutputStream
import java.io.File

object Id3Tagger {
    private const val TAG = "Id3Tagger"
    private const val MAX_ARTWORK_DIMENSION_PX = 1000
    private const val MAX_ARTWORK_BYTES = 300 * 1024

    val artworkJpegQualities = intArrayOf(85, 70, 55, 40)

    var defaultId3v2Version: Int = 3
        private set

    fun setDefaultId3v2Version(version: Int) {
        if (version != 3 && version != 4) {
            Log.w(TAG, "setDefaultId3v2Version: unsupported version $version, keeping $defaultId3v2Version")
            return
        }
        defaultId3v2Version = version
    }

    fun id3v2VersionOf(tag: Tag?): Int? = when (tag) {
        is ID3v22Tag -> 2
        is ID3v23Tag -> 3
        is ID3v24Tag -> 4
        else -> null
    }

    init {
        TagOptionSingleton.getInstance().isAndroid = true
    }

    const val WRITE_OK = 0
    const val WRITE_REFUSED = 1
    const val WRITE_PARTIAL = 2

    fun writeTags(filePath: String, metadata: Map<String, String>): Int {
        return try {
            val audioFile = AudioFileIO.read(File(filePath))
            if (id3v2VersionOf(audioFile.tag) == null) {
                TagOptionSingleton.getInstance().setID3V2Version(
                    if (defaultId3v2Version == 4) ID3V2Version.ID3_V24 else ID3V2Version.ID3_V23
                )
            }
            val tag = audioFile.tagOrCreateAndSetDefault
            val failed = mutableListOf<String>()

            metadata.forEach { (key, value) ->
                try {
                    when (key.uppercase()) {
                        "TITLE" -> if (value.isEmpty()) tag.deleteField(FieldKey.TITLE) else tag.setField(FieldKey.TITLE, value)
                        "ARTIST" -> if (value.isEmpty()) tag.deleteField(FieldKey.ARTIST) else tag.setField(FieldKey.ARTIST, value)
                        "ALBUM" -> if (value.isEmpty()) tag.deleteField(FieldKey.ALBUM) else tag.setField(FieldKey.ALBUM, value)
                        "ALBUM_ARTIST" -> if (value.isEmpty()) tag.deleteField(FieldKey.ALBUM_ARTIST) else tag.setField(FieldKey.ALBUM_ARTIST, value)
                        "YEAR" -> if (value.isEmpty()) tag.deleteField(FieldKey.YEAR) else tag.setField(FieldKey.YEAR, value)
                        "GENRE" -> if (value.isEmpty()) tag.deleteField(FieldKey.GENRE) else tag.setField(FieldKey.GENRE, value)
                        "DISC_NO" -> if (value.isEmpty()) tag.deleteField(FieldKey.DISC_NO) else tag.setField(FieldKey.DISC_NO, value)
                        "TRACK" -> if (value.isEmpty()) tag.deleteField(FieldKey.TRACK) else tag.setField(FieldKey.TRACK, value)
                        "TRACK_TOTAL" -> if (value.isEmpty()) tag.deleteField(FieldKey.TRACK_TOTAL) else tag.setField(FieldKey.TRACK_TOTAL, value)
                        "DISC_TOTAL" -> if (value.isEmpty()) tag.deleteField(FieldKey.DISC_TOTAL) else tag.setField(FieldKey.DISC_TOTAL, value)
                        "COMMENT" -> if (value.isEmpty()) tag.deleteField(FieldKey.COMMENT) else tag.setField(FieldKey.COMMENT, value)
                        "COMPOSER" -> if (value.isEmpty()) tag.deleteField(FieldKey.COMPOSER) else tag.setField(FieldKey.COMPOSER, value)
                        "PRODUCER" -> if (value.isEmpty()) tag.deleteField(FieldKey.PRODUCER) else tag.setField(FieldKey.PRODUCER, value)
                        "LYRICS" -> if (value.isEmpty()) tag.deleteField(FieldKey.LYRICS) else tag.setField(FieldKey.LYRICS, value)
                        "ENCODER" -> if (value.isEmpty()) tag.deleteField(FieldKey.ENCODER) else tag.setField(FieldKey.ENCODER, value)
                        "LANGUAGE" -> if (value.isEmpty()) tag.deleteField(FieldKey.LANGUAGE) else tag.setField(FieldKey.LANGUAGE, value)
                        "REPLAYGAIN_TRACK_GAIN" -> setReplayGainTag(tag, "REPLAYGAIN_TRACK_GAIN", value)
                        "REPLAYGAIN_TRACK_PEAK" -> setReplayGainTag(tag, "REPLAYGAIN_TRACK_PEAK", value)
                        "REPLAYGAIN_ALBUM_GAIN" -> setReplayGainTag(tag, "REPLAYGAIN_ALBUM_GAIN", value)
                        "REPLAYGAIN_ALBUM_PEAK" -> setReplayGainTag(tag, "REPLAYGAIN_ALBUM_PEAK", value)
                        "ARTWORK_BASE64" -> {
                            tag.deleteArtworkField()
                            if (value.isNotEmpty()) writeArtwork(tag, Base64.decode(value, Base64.DEFAULT))
                        }
                    }
                } catch (e: Throwable) {
                    failed.add("$key [${e.javaClass.simpleName}]")
                    Log.w(TAG, "writeTags: field '$key' failed on $filePath", e)
                }
            }
            try {
                audioFile.commit()
            } catch (e: Throwable) {
                Log.e(TAG, "writeTags: $filePath commit failed outright", e)
                return WRITE_REFUSED
            }
            if (failed.isNotEmpty()) {
                Log.w(TAG, "writeTags: $filePath committed but ${failed.size} field(s) failed: $failed")
                WRITE_PARTIAL
            } else {
                WRITE_OK
            }
        } catch (e: Throwable) {
            Log.e(TAG, "writeTags: $filePath failed outright", e)
            WRITE_REFUSED
        }
    }

    private fun writeArtwork(tag: Tag, bytes: ByteArray) {
        val capped = capArtwork(bytes)
        val mime = sniffImageMime(capped)
        val (width, height) = imageSize(capped)
        when (tag) {
            is FlacTag -> tag.setField(tag.createArtworkField(capped, PictureTypes.DEFAULT_ID, mime, "", width, height, 24, 0))
            is VorbisCommentTag -> {
                val picture = MetadataBlockDataPicture(capped, PictureTypes.DEFAULT_ID, mime, "", width, height, 24, 0)
                tag.setField(tag.createField(VorbisCommentFieldKey.METADATA_BLOCK_PICTURE, Base64.encodeToString(picture.rawContent, Base64.NO_WRAP)))
            }
            else -> {
                val artwork = ArtworkFactory.getNew()
                artwork.binaryData = capped
                artwork.mimeType = mime
                artwork.pictureType = PictureTypes.DEFAULT_ID
                tag.setField(artwork)
            }
        }
    }

    fun artworkNeedsCap(bytes: ByteArray, width: Int, height: Int): Boolean {
        if (bytes.size > MAX_ARTWORK_BYTES) return true
        return width > MAX_ARTWORK_DIMENSION_PX || height > MAX_ARTWORK_DIMENSION_PX
    }

    fun cappedArtworkDimensions(width: Int, height: Int): Pair<Int, Int> {
        if (width <= 0 || height <= 0) return Pair(width, height)
        if (width <= MAX_ARTWORK_DIMENSION_PX && height <= MAX_ARTWORK_DIMENSION_PX) return Pair(width, height)
        val scale = MAX_ARTWORK_DIMENSION_PX.toDouble() / maxOf(width, height)
        return Pair(maxOf(1, (width * scale).toInt()), maxOf(1, (height * scale).toInt()))
    }

    fun artworkSampleSize(width: Int, height: Int): Int {
        var sample = 1
        while (width / sample > MAX_ARTWORK_DIMENSION_PX || height / sample > MAX_ARTWORK_DIMENSION_PX) sample *= 2
        return sample
    }

    private fun capArtwork(bytes: ByteArray): ByteArray {
        val (width, height) = imageSize(bytes)
        if (!artworkNeedsCap(bytes, width, height)) return bytes
        try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return bytes
            val (targetWidth, targetHeight) = cappedArtworkDimensions(bounds.outWidth, bounds.outHeight)
            val decodeOpts = BitmapFactory.Options().apply {
                inSampleSize = artworkSampleSize(bounds.outWidth, bounds.outHeight)
            }
            val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, decodeOpts) ?: return bytes
            val scaled = if (decoded.width != targetWidth || decoded.height != targetHeight) {
                Bitmap.createScaledBitmap(decoded, targetWidth, targetHeight, true)
            } else {
                decoded
            }
            try {
                for (quality in artworkJpegQualities) {
                    val out = ByteArrayOutputStream()
                    if (scaled.compress(Bitmap.CompressFormat.JPEG, quality, out)) {
                        val encoded = out.toByteArray()
                        if (encoded.size <= MAX_ARTWORK_BYTES || quality == artworkJpegQualities.last()) return encoded
                    }
                }
                return bytes
            } finally {
                if (scaled !== decoded) decoded.recycle()
                scaled.recycle()
            }
        } catch (e: Throwable) {
            Log.w(TAG, "capArtwork: normalization failed, storing artwork as-is", e)
            return bytes
        }
    }

    private fun imageSize(bytes: ByteArray): Pair<Int, Int> {
        fun u8(i: Int) = bytes[i].toInt() and 0xFF
        fun u16(i: Int) = (u8(i) shl 8) or u8(i + 1)
        fun u32(i: Int) = (u16(i) shl 16) or u16(i + 2)
        if (bytes.size > 24 && u8(0) == 0x89 && u8(1) == 0x50) return Pair(u32(16), u32(20))
        if (bytes.size < 4 || u8(0) != 0xFF || u8(1) != 0xD8) return Pair(0, 0)
        var i = 2
        while (i + 9 < bytes.size) {
            if (u8(i) != 0xFF) { i++; continue }
            val marker = u8(i + 1)
            if (marker == 0xFF) { i++; continue }
            if (marker == 0xD8 || marker == 0x01 || marker in 0xD0..0xD7) { i += 2; continue }
            val isFrame = marker in 0xC0..0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC
            if (isFrame) return Pair(u16(i + 7), u16(i + 5))
            i += 2 + u16(i + 2)
        }
        return Pair(0, 0)
    }

    fun readTags(filePath: String, skipArtwork: Boolean = false): Map<String, String> {
        val tags = mutableMapOf<String, String>()
        try {
            val audioFile = AudioFileIO.read(File(filePath))
            try {
                tags["DURATION_MS"] = ((audioFile.audioHeader?.preciseTrackLength ?: 0.0) * 1000).toLong().toString()
            } catch (_: Exception) {}
            val tag = audioFile.tag ?: return tags

            tags["ID3V2_VERSION"] = id3v2VersionOf(tag)?.toString() ?: ""
            tags["TITLE"] = first(tag, FieldKey.TITLE)
            tags["ARTIST"] = first(tag, FieldKey.ARTIST)
            tags["ALBUM"] = first(tag, FieldKey.ALBUM)
            tags["ALBUM_ARTIST"] = first(tag, FieldKey.ALBUM_ARTIST)
            tags["YEAR"] = first(tag, FieldKey.YEAR)
            tags["GENRE"] = first(tag, FieldKey.GENRE)
            tags["DISC_NO"] = first(tag, FieldKey.DISC_NO)
            tags["TRACK"] = first(tag, FieldKey.TRACK)
            tags["TRACK_TOTAL"] = first(tag, FieldKey.TRACK_TOTAL)
            tags["DISC_TOTAL"] = first(tag, FieldKey.DISC_TOTAL)
            tags["COMMENT"] = first(tag, FieldKey.COMMENT)
            tags["COMPOSER"] = first(tag, FieldKey.COMPOSER)
            tags["PRODUCER"] = first(tag, FieldKey.PRODUCER)
            tags["LYRICS"] = first(tag, FieldKey.LYRICS)
            tags["ENCODER"] = first(tag, FieldKey.ENCODER)
            tags["LANGUAGE"] = first(tag, FieldKey.LANGUAGE)

            if (!skipArtwork) {
                try {
                    val data = tag.firstArtwork?.binaryData
                    if (data != null && data.isNotEmpty()) tags["ARTWORK_BASE64"] = Base64.encodeToString(data, Base64.NO_WRAP)
                } catch (_: Throwable) {}
            }
            
            val replayGainFields = listOf("REPLAYGAIN_TRACK_GAIN", "REPLAYGAIN_TRACK_PEAK", "REPLAYGAIN_ALBUM_GAIN", "REPLAYGAIN_ALBUM_PEAK")
            replayGainFields.forEach { fieldName ->
                val value = getReplayGainTag(tag, fieldName)
                if (value.isNotEmpty()) tags[fieldName] = value
            }
        } catch (e: Throwable) {
        }
        return tags
    }

    private fun first(tag: org.jaudiotagger.tag.Tag, key: FieldKey): String {
        return try { tag.getFirst(key) ?: "" } catch (_: Throwable) { "" }
    }

    private fun sniffImageMime(bytes: ByteArray): String {
        if (bytes.size > 4 && bytes[0] == 0x89.toByte() && bytes[1] == 0x50.toByte() && bytes[2] == 0x4E.toByte() && bytes[3] == 0x47.toByte()) return "image/png"
        return "image/jpeg"
    }

    private fun setReplayGainTag(tag: org.jaudiotagger.tag.Tag, fieldName: String, value: String) {
        try {
            val id3Tag = tag as? AbstractID3v2Tag ?: return
            val kept = mutableListOf<TagField>()
            for (f in id3Tag.getFields("TXXX")) {
                val body = (f as? AbstractID3v2Frame)?.body as? FrameBodyTXXX
                if (body?.description != fieldName) kept.add(f)
            }
            id3Tag.removeFrame("TXXX")
            for (f in kept) id3Tag.addField(f)
            if (value.isNotEmpty()) {
                val body = FrameBodyTXXX()
                body.description = fieldName
                body.text = value
                val frame: AbstractID3v2Frame = when (id3Tag) {
                    is ID3v23Tag -> ID3v23Frame("TXXX")
                    else -> ID3v24Frame("TXXX")
                }
                frame.body = body
                id3Tag.addField(frame)
            }
        } catch (_: Exception) {}
    }

    private fun getReplayGainTag(tag: org.jaudiotagger.tag.Tag, fieldName: String): String {
        try {
            val id3Tag = tag as? AbstractID3v2Tag ?: return ""
            val fields = id3Tag.getFields("TXXX")
            for (f in fields) {
                try {
                    val body = (f as? AbstractID3v2Frame)?.body as? FrameBodyTXXX
                    if (body?.description == fieldName) return body.text ?: ""
                } catch (_: Exception) {}
            }
        } catch (_: Exception) {}
        return ""
    }
}