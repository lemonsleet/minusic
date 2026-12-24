package com.lemonsleet.minusic

import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.ByteArrayInputStream

class RawTagReaderTest {
    @Test
    fun `ID3v2_3 skips extended header and splits slash separated genres`() {
        val text = byteArrayOf(3) + "摇滚/现场".toByteArray()
        val frame = "TCON".toByteArray() + bigEndian(text.size) + byteArrayOf(0, 0) + text
        val extended = bigEndian(4)
        val body = extended + frame
        val tag = "ID3".toByteArray() + byteArrayOf(3, 0, 0x40) + syncSafe(body.size) + body

        assertEquals(listOf("摇滚", "现场"), RawTagReader.readGenres(tag))
    }

    @Test
    fun `TCON after a large APIC frame is still read`() {
        val artwork = ByteArray(5 * 1024 * 1024)
        val apic = "APIC".toByteArray() + syncSafe(artwork.size) + byteArrayOf(0, 0) + artwork
        val text = byteArrayOf(3) + "独立".toByteArray()
        val tcon = "TCON".toByteArray() + syncSafe(text.size) + byteArrayOf(0, 0) + text
        val body = apic + tcon
        val tag = "ID3".toByteArray() + byteArrayOf(4, 0, 0) + syncSafe(body.size) + body

        assertEquals(listOf("独立"), RawTagReader.readGenres(tag))
    }

    @Test
    fun `Ogg Vorbis comment packet is reassembled across pages`() {
        val vendor = ByteArray(300) { 'x'.code.toByte() }
        val comment = "GENRE=电子".toByteArray()
        val body = littleEndian(vendor.size) + vendor + littleEndian(1) +
            littleEndian(comment.size) + comment
        val packet = byteArrayOf(3) + "vorbis".toByteArray() + body
        val first = oggPage(packet.copyOfRange(0, 255), false)
        val second = oggPage(packet.copyOfRange(255, packet.size), true)

        assertEquals(listOf("电子"), RawTagReader.readGenres(first + second))
    }

    @Test
    fun `truncated malicious lengths fail closed without throwing`() {
        val bytes = "fLaC".toByteArray() + byteArrayOf(4, 0x7f, 0x7f, 0x7f, 1, 0)

        assertEquals(emptyList<String>(), RawTagReader.readGenres(bytes))
    }

    @Test
    fun `bounded reader supports streams larger than the tag budget`() {
        val input = ByteArrayInputStream(ByteArray(RawTagReader.READ_LIMIT + 128))

        val bytes = RawTagReader.readBounded(input)

        assertEquals(RawTagReader.READ_LIMIT, bytes.size)
    }

    @Test
    fun `ID3v2_4 preserves repeated null separated TCON values`() {
        val text = byteArrayOf(3) + "摇滚\u0000独立".toByteArray(Charsets.UTF_8)
        val frame = "TCON".toByteArray(Charsets.US_ASCII) +
            syncSafe(text.size) + byteArrayOf(0, 0) + text
        val tag = "ID3".toByteArray(Charsets.US_ASCII) +
            byteArrayOf(4, 0, 0) + syncSafe(frame.size) + frame

        assertEquals(listOf("摇滚", "独立"), RawTagReader.readGenres(tag))
    }

    @Test
    fun `FLAC Vorbis comments preserve repeated GENRE entries`() {
        val vendor = "test".toByteArray()
        val comments = listOf("GENRE=古典", "genre=现场")
        var body = littleEndian(vendor.size) + vendor + littleEndian(comments.size)
        for (comment in comments) {
            val bytes = comment.toByteArray()
            body += littleEndian(bytes.size) + bytes
        }
        val block = byteArrayOf(4) + body.size.to3Bytes() + body
        val bytes = "fLaC".toByteArray() + block

        assertEquals(listOf("古典", "现场"), RawTagReader.readGenres(bytes))
    }

    @Test
    fun `Ogg Vorbis comments are read without treating MediaStore as multi value`() {
        val vendor = "test".toByteArray()
        val comment = "GENRE=电子".toByteArray()
        val body = littleEndian(vendor.size) + vendor + littleEndian(1) +
            littleEndian(comment.size) + comment
        val bytes = oggPage(byteArrayOf(3) + "vorbis".toByteArray() + body, false)

        assertEquals(listOf("电子"), RawTagReader.readGenres(bytes))
    }

    private fun syncSafe(value: Int): ByteArray = byteArrayOf(
        ((value shr 21) and 0x7f).toByte(),
        ((value shr 14) and 0x7f).toByte(),
        ((value shr 7) and 0x7f).toByte(),
        (value and 0x7f).toByte(),
    )

    private fun bigEndian(value: Int): ByteArray = byteArrayOf(
        (value shr 24).toByte(),
        (value shr 16).toByte(),
        (value shr 8).toByte(),
        value.toByte(),
    )

    private fun oggPage(payload: ByteArray, continued: Boolean): ByteArray {
        val header = ByteArray(27)
        header[0] = 'O'.code.toByte()
        header[1] = 'g'.code.toByte()
        header[2] = 'g'.code.toByte()
        header[3] = 'S'.code.toByte()
        header[5] = if (continued) 1 else 0
        header[26] = 1
        val lacing = if (payload.size == 255) byteArrayOf(255.toByte()) else byteArrayOf(payload.size.toByte())
        return header + lacing + payload
    }

    private fun littleEndian(value: Int): ByteArray = byteArrayOf(
        value.toByte(),
        (value shr 8).toByte(),
        (value shr 16).toByte(),
        (value shr 24).toByte(),
    )

    private fun Int.to3Bytes(): ByteArray = byteArrayOf(
        (this shr 16).toByte(),
        (this shr 8).toByte(),
        toByte(),
    )
}
