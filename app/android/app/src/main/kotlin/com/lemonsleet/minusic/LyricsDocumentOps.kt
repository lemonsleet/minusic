package com.lemonsleet.minusic

import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.charset.Charset
import java.nio.charset.CodingErrorAction
import java.nio.charset.StandardCharsets

class LyricsDocumentTooLarge : Exception("Lyrics document exceeds 2 MiB")

/** Pure size-capped, BOM/NUL-aware text decoding for imported .lrc/.txt lyrics. */
object LyricsDocumentOps {
    const val maxBytes: Int = 2 * 1024 * 1024

    fun decode(input: InputStream): String {
        val bytes = readCapped(input)
        val raw = when {
            bytes.startsWith(0xFF, 0xFE, 0x00, 0x00) ->
                decodeStrict(bytes, 4, Charset.forName("UTF-32LE")) ?: String(bytes, 4, bytes.size - 4, Charset.forName("UTF-32LE"))
            bytes.startsWith(0x00, 0x00, 0xFE, 0xFF) ->
                decodeStrict(bytes, 4, Charset.forName("UTF-32BE")) ?: String(bytes, 4, bytes.size - 4, Charset.forName("UTF-32BE"))
            bytes.startsWith(0xEF, 0xBB, 0xBF) ->
                decodeStrict(bytes, 3, StandardCharsets.UTF_8) ?: String(bytes, 3, bytes.size - 3, StandardCharsets.UTF_8)
            bytes.startsWith(0xFF, 0xFE) ->
                decodeStrict(bytes, 2, StandardCharsets.UTF_16LE) ?: String(bytes, 2, bytes.size - 2, StandardCharsets.UTF_16LE)
            bytes.startsWith(0xFE, 0xFF) ->
                decodeStrict(bytes, 2, StandardCharsets.UTF_16BE) ?: String(bytes, 2, bytes.size - 2, StandardCharsets.UTF_16BE)
            else -> decodeWithoutBom(bytes)
        }
        return raw.removePrefix("\uFEFF").replace("\r\n", "\n").replace('\r', '\n')
    }

    private fun decodeWithoutBom(bytes: ByteArray): String {
        // NUL bytes are valid UTF-8, so UTF-16 without BOM must be detected before UTF-8.
        val pairs = minOf(bytes.size - 1, 512) / 2
        if (pairs >= 4) {
            var evenNuls = 0
            var oddNuls = 0
            for (i in 0 until pairs * 2 step 2) {
                if (bytes[i] == 0.toByte()) evenNuls++
                if (bytes[i + 1] == 0.toByte()) oddNuls++
            }
            if (oddNuls * 10 > pairs * 6) decodeStrict(bytes, 0, StandardCharsets.UTF_16LE)?.let { return it }
            if (evenNuls * 10 > pairs * 6) decodeStrict(bytes, 0, StandardCharsets.UTF_16BE)?.let { return it }
        }
        decodeStrict(bytes, 0, StandardCharsets.UTF_8)?.let { return it }
        decodeStrict(bytes, 0, charset("GB18030"))?.let { return it }
        return String(bytes, StandardCharsets.UTF_8)
    }

    private fun ByteArray.startsWith(vararg prefix: Int): Boolean {
        if (size < prefix.size) return false
        for (i in prefix.indices) if (this[i] != prefix[i].toByte()) return false
        return true
    }

    private fun decodeStrict(bytes: ByteArray, offset: Int, charset: Charset): String? {
        val length = bytes.size - offset
        if (length < 0 || (length % 2 != 0 &&
                (charset == StandardCharsets.UTF_16LE || charset == StandardCharsets.UTF_16BE ||
                 charset.name().startsWith("UTF-32", ignoreCase = true)))) return null
        return try {
            charset.newDecoder()
                .onMalformedInput(CodingErrorAction.REPORT)
                .onUnmappableCharacter(CodingErrorAction.REPORT)
                .decode(ByteBuffer.wrap(bytes, offset, length))
                .toString()
        } catch (_: Exception) {
            null
        }
    }

    private fun readCapped(input: InputStream): ByteArray {
        val out = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        var total = 0
        while (true) {
            val read = input.read(buffer)
            if (read < 0) break
            total += read
            if (total > maxBytes) throw LyricsDocumentTooLarge()
            out.write(buffer, 0, read)
        }
        return out.toByteArray()
    }
}
