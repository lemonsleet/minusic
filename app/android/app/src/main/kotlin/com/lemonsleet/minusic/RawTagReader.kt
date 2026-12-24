package com.lemonsleet.minusic

import android.content.Context
import android.net.Uri
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.io.SequenceInputStream
import java.nio.charset.Charset

/** Reads original multi-value genre tags without MediaStore's single GENRE. */
object RawTagReader {
    internal const val READ_LIMIT = 4 * 1024 * 1024
    private const val MAX_TEXT_FRAME = 1024 * 1024
    private const val MAX_COMMENT_PACKET = 16 * 1024 * 1024

    fun readGenres(context: Context, uri: Uri): List<String> =
        context.contentResolver.openInputStream(uri)?.use { readGenres(it) }.orEmpty()

    internal fun readGenres(bytes: ByteArray): List<String> = readGenres(ByteArrayInputStream(bytes))

    private fun readGenres(input: InputStream): List<String> {
        val prefix = input.readUpTo(10)
        if (prefix.size >= 3 && prefix.copyOfRange(0, 3).decodeToString() == "ID3") {
            return readId3(input, prefix)
        }
        if (prefix.size >= 4 && prefix.copyOfRange(0, 4).decodeToString() == "fLaC") {
            return readFlac(SequenceInputStream(ByteArrayInputStream(prefix.copyOfRange(4, prefix.size)), input))
        }
        return readOgg(SequenceInputStream(ByteArrayInputStream(prefix), input))
    }

    private fun readId3(input: InputStream, header: ByteArray): List<String> {
        if (header.size < 10) return emptyList()
        val major = header[3].toInt()
        val flags = header[5].toInt() and 0xff
        val tagSize = synchSafe(header, 6) ?: return emptyList()
        var remaining = tagSize
        if (flags and 0x40 != 0) {
            val extendedHeader = input.readUpTo(4)
            if (extendedHeader.size < 4) return emptyList()
            val extendedSize = if (major >= 4) synchSafe(extendedHeader, 0) else bigEndian(extendedHeader, 0)
            if (extendedSize == null || extendedSize < 4) return emptyList()
            val bodySize = extendedSize - 4
            if (!input.skipFully(bodySize)) return emptyList()
            remaining -= extendedSize
        }
        while (remaining >= 10) {
            val frameHeader = input.readUpTo(10)
            if (frameHeader.size < 10) return emptyList()
            val frameId = frameHeader.copyOfRange(0, 4).decodeToString()
            if (frameId.any { it !in 'A'..'Z' && it !in '0'..'9' }) return emptyList()
            val size = if (major >= 4) synchSafe(frameHeader, 4) else bigEndian(frameHeader, 4)
            if (size == null || size < 0 || size > remaining - 10) return emptyList()
            if (frameId == "TCON") {
                if (size < 2 || size > MAX_TEXT_FRAME) return emptyList()
                val content = input.readUpTo(size)
                if (content.size < size) return emptyList()
                return decodeId3Text(content)
                    .split('\u0000')
                    .flatMap { if (major < 4) it.split('/', ';') else listOf(it) }
                    .map { it.trim() }
                    .filter { it.isNotEmpty() }
            }
            if (!input.skipFully(size)) return emptyList()
            remaining -= 10 + size
        }
        return emptyList()
    }

    private fun readFlac(input: InputStream): List<String> {
        while (true) {
            val header = input.readUpTo(4)
            if (header.size < 4) return emptyList()
            val type = header[0].toInt() and 0x7f
            val size = ((header[1].toInt() and 0xff) shl 16) or
                ((header[2].toInt() and 0xff) shl 8) or
                (header[3].toInt() and 0xff)
            if (type == 4) {
                if (size > MAX_COMMENT_PACKET) return emptyList()
                val body = input.readUpTo(size)
                if (body.size < size) return emptyList()
                return readVorbisComments(body, 0)
            }
            if (!input.skipFully(size)) return emptyList()
            if (header[0].toInt() and 0x80 != 0) return emptyList()
        }
    }

    private fun readOgg(input: InputStream): List<String> {
        val packet = ByteArrayOutputStream()
        while (true) {
            val header = input.readUpTo(27)
            if (header.size < 27 || header.copyOfRange(0, 4).decodeToString() != "OggS") {
                return emptyList()
            }
            val segmentCount = header[26].toInt() and 0xff
            val lacing = input.readUpTo(segmentCount)
            if (lacing.size < segmentCount) return emptyList()
            for (value in lacing) {
                val length = value.toInt() and 0xff
                if (packet.size() + length > MAX_COMMENT_PACKET) return emptyList()
                val body = input.readUpTo(length)
                if (body.size < length) return emptyList()
                packet.write(body)
                if (value.toInt() and 0xff < 255) {
                    val bytes = packet.toByteArray()
                    val vorbisOffset = markerOffset(bytes, byteArrayOf(3) + "vorbis".toByteArray())
                    if (vorbisOffset != null) return readVorbisComments(bytes, vorbisOffset)
                    val opusOffset = markerOffset(bytes, "OpusTags".toByteArray())
                    if (opusOffset != null) return readVorbisComments(bytes, opusOffset)
                    packet.reset()
                }
            }
        }
    }

    private fun readVorbisComments(bytes: ByteArray, start: Int): List<String> {
        var offset = start
        val vendorLength = littleEndian(bytes, offset) ?: return emptyList()
        if (vendorLength < 0 || vendorLength > MAX_COMMENT_PACKET) return emptyList()
        offset += 4 + vendorLength
        val count = littleEndian(bytes, offset) ?: return emptyList()
        offset += 4
        if (count < 0 || count > 10000) return emptyList()
        val genres = mutableListOf<String>()
        repeat(count) {
            val length = littleEndian(bytes, offset) ?: return genres
            offset += 4
            if (length < 0 || offset + length > bytes.size) return genres
            val comment = String(bytes, offset, length, Charsets.UTF_8)
            offset += length
            val separator = comment.indexOf('=')
            if (separator > 0 && comment.substring(0, separator).equals("GENRE", true)) {
                genres += comment.substring(separator + 1)
            }
        }
        return genres
    }

    private fun decodeId3Text(content: ByteArray): String {
        val encoding = content[0].toInt() and 0xff
        val body = content.copyOfRange(1, content.size)
        val charset: Charset = when (encoding) {
            0 -> Charsets.ISO_8859_1
            1 -> Charsets.UTF_16
            2 -> Charsets.UTF_16BE
            else -> Charsets.UTF_8
        }
        return String(body, charset).trimEnd('\u0000')
    }

    private fun markerOffset(bytes: ByteArray, marker: ByteArray): Int? {
        if (bytes.size < marker.size) return null
        for (index in 0..bytes.size - marker.size) {
            var matches = true
            for (part in marker.indices) {
                if (bytes[index + part] != marker[part]) {
                    matches = false
                    break
                }
            }
            if (matches) return index + marker.size
        }
        return null
    }

    internal fun readBounded(input: InputStream): ByteArray = input.readUpTo(READ_LIMIT)

    private fun InputStream.readUpTo(limit: Int): ByteArray {
        val output = ByteArrayOutputStream(minOf(limit, 8192))
        val buffer = ByteArray(minOf(8192, maxOf(1, limit)))
        var remaining = limit
        while (remaining > 0) {
            val count = read(buffer, 0, minOf(buffer.size, remaining))
            if (count < 0) break
            if (count == 0) continue
            output.write(buffer, 0, count)
            remaining -= count
        }
        return output.toByteArray()
    }

    private fun InputStream.skipFully(byteCount: Int): Boolean {
        var remaining = byteCount
        val buffer = ByteArray(8192)
        while (remaining > 0) {
            val count = read(buffer, 0, minOf(buffer.size, remaining))
            if (count < 0) return false
            if (count == 0) continue
            remaining -= count
        }
        return true
    }

    private fun synchSafe(bytes: ByteArray, offset: Int): Int? {
        if (offset + 4 > bytes.size) return null
        var value = 0
        for (index in offset until offset + 4) {
            val part = bytes[index].toInt() and 0xff
            if (part and 0x80 != 0) return null
            value = (value shl 7) or part
        }
        return value
    }

    private fun bigEndian(bytes: ByteArray, offset: Int): Int? {
        if (offset + 4 > bytes.size) return null
        return ((bytes[offset].toInt() and 0xff) shl 24) or
            ((bytes[offset + 1].toInt() and 0xff) shl 16) or
            ((bytes[offset + 2].toInt() and 0xff) shl 8) or
            (bytes[offset + 3].toInt() and 0xff)
    }

    private fun littleEndian(bytes: ByteArray, offset: Int): Int? {
        if (offset < 0 || offset + 4 > bytes.size) return null
        return (bytes[offset].toInt() and 0xff) or
            ((bytes[offset + 1].toInt() and 0xff) shl 8) or
            ((bytes[offset + 2].toInt() and 0xff) shl 16) or
            ((bytes[offset + 3].toInt() and 0xff) shl 24)
    }
}