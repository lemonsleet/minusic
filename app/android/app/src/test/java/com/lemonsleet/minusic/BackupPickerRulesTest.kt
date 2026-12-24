package com.lemonsleet.minusic

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BackupPickerRulesTest {
    @Test
    fun `open filter accepts json plus plain text and octet-stream from DocumentsProviders`() {
        assertEquals("*/*", BackupPickerRules.openMimeType)
        assertTrue(BackupPickerRules.openExtraMimeTypes.contains("application/json"))
        assertTrue(BackupPickerRules.openExtraMimeTypes.contains("text/plain"))
        assertTrue(BackupPickerRules.openExtraMimeTypes.contains("application/octet-stream"))
    }

    @Test
    fun `persistable flags use only granted read and write bits`() {
        val read = 1
        val write = 2
        assertEquals(0, BackupPickerRules.persistableFlags(0, read, write))
        assertEquals(read, BackupPickerRules.persistableFlags(read or 64, read, write))
        assertEquals(write, BackupPickerRules.persistableFlags(write or 128, read, write))
        assertEquals(read or write, BackupPickerRules.persistableFlags(read or write or 4, read, write))
    }
}
