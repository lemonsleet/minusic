package com.lemonsleet.minusic

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import java.io.ByteArrayInputStream

class BackupDocumentBridgeTest {
    @Test
    fun `reads and writes UTF-8 backup text`() {
        val text = """{"format":"minusic-backup","note":"音乐"}"""
        val bytes = BackupDocumentOps.encode(text)
        assertEquals(text, BackupDocumentOps.decode(bytes.inputStream()))
    }

    @Test
    fun `rejects documents above the 32 MiB cap before decoding`() {
        assertThrows(BackupDocumentTooLarge::class.java) {
            BackupDocumentOps.read(ByteArrayInputStream(ByteArray(BackupDocumentOps.maxBytes + 1)))
        }
    }

    @Test
    fun `rejects encoded documents above the 32 MiB cap before writing`() {
        val oversized = "a".repeat(BackupDocumentOps.maxBytes + 1)
        assertThrows(BackupDocumentTooLarge::class.java) {
            BackupDocumentOps.encode(oversized)
        }
    }
}
