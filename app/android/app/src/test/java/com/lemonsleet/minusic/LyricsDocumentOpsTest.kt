package com.lemonsleet.minusic

import java.io.ByteArrayInputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class LyricsDocumentOpsTest {
    @Test
    fun `utf8 bom and crlf are normalized`() {
        val text = "[00:01.00]第一句\r\n第二句"
        val bytes = byteArrayOf(0xEF.toByte(), 0xBB.toByte(), 0xBF.toByte()) + text.toByteArray(Charsets.UTF_8)
        assertEquals("[00:01.00]第一句\n第二句", LyricsDocumentOps.decode(ByteArrayInputStream(bytes)))
    }

    @Test
    fun `gb18030 lyrics decode without replacement characters`() {
        val text = "[00:02.00]后来遇见他"
        val bytes = text.toByteArray(charset("GB18030"))
        assertEquals(text, LyricsDocumentOps.decode(ByteArrayInputStream(bytes)))
    }

    @Test
    fun `utf16 little endian bom is decoded`() {
        val text = "中文歌词\nEnglish"
        val bytes = byteArrayOf(0xFF.toByte(), 0xFE.toByte()) + text.toByteArray(Charsets.UTF_16LE)
        assertEquals(text, LyricsDocumentOps.decode(ByteArrayInputStream(bytes)))
    }

    @Test
    fun `files above 2 MiB are rejected`() {
        val huge = ByteArray(LyricsDocumentOps.maxBytes + 1) { 'a'.code.toByte() }
        var rejected = false
        try {
            LyricsDocumentOps.decode(ByteArrayInputStream(huge))
        } catch (_: LyricsDocumentTooLarge) {
            rejected = true
        }
        assertTrue(rejected)
    }

    @Test
    fun `utf16 without bom is detected by nul parity`() {
        val text = "中文歌词\nSecond line"
        val decoded = LyricsDocumentOps.decode(ByteArrayInputStream(text.toByteArray(Charsets.UTF_16LE)))
        assertEquals(text, decoded)
    }

    @Test
    fun `utf32 little endian bom is not mistaken for utf16`() {
        val text = "UTF32歌词"
        val bytes = byteArrayOf(0xFF.toByte(), 0xFE.toByte(), 0x00, 0x00) + text.toByteArray(charset("UTF-32LE"))
        assertEquals(text, LyricsDocumentOps.decode(ByteArrayInputStream(bytes)))
    }
}
