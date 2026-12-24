package com.lemonsleet.minusic

import java.io.ByteArrayOutputStream
import java.io.InputStream

/** Thrown when a backup document exceeds the read cap (32 MiB). */
class BackupDocumentTooLarge : Exception("Backup document exceeds 32 MiB")

/**
 * Pure UTF-8/size-cap helpers for the SAF backup bridge, kept free of Android
 * framework types so the read/size rules are unit-testable on the JVM. The
 * activity owns the picker intent and persisted URI permissions.
 */
object BackupDocumentOps {
    const val maxBytes: Int = 32 * 1024 * 1024

    fun encode(text: String): ByteArray {
        val bytes = text.toByteArray(Charsets.UTF_8)
        if (bytes.size > maxBytes) throw BackupDocumentTooLarge()
        return bytes
    }

    fun read(input: InputStream): ByteArray {
        val out = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        var total = 0
        while (true) {
            val read = input.read(buffer)
            if (read < 0) break
            total += read
            if (total > maxBytes) throw BackupDocumentTooLarge()
            out.write(buffer, 0, read)
        }
        return out.toByteArray()
    }

    fun decode(input: InputStream): String = read(input).toString(Charsets.UTF_8)
}
