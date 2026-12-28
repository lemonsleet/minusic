package com.lemonsleet.minusic

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LibraryBridgeRulesTest {
    @Test
    fun `projection uses RELATIVE_PATH only from API 29`() {
        for (sdk in listOf(26, 27, 28)) {
            val projection = LibraryBridgeRules.mediaStoreProjection(sdk).toList()
            assertFalse("sdk $sdk must not query relative_path", projection.contains("relative_path"))
            assertTrue("sdk $sdk falls back to _data", projection.contains("_data"))
        }
        for (sdk in listOf(29, 34, 37)) {
            val projection = LibraryBridgeRules.mediaStoreProjection(sdk).toList()
            assertTrue("sdk $sdk queries relative_path", projection.contains("relative_path"))
            assertFalse("sdk $sdk must not query _data", projection.contains("_data"))
        }
    }

    @Test
    fun `projection keeps the shared metadata columns on every SDK`() {
        val expected = listOf(
            "_id", "title", "artist", "artist_id", "album", "duration",
            "_display_name", "mime_type", "_size", "date_modified",
        )
        assertEquals(expected, LibraryBridgeRules.mediaStoreProjection(28).dropLast(1))
        assertEquals(expected, LibraryBridgeRules.mediaStoreProjection(29).dropLast(1))
    }

    @Test
    fun `relative path joins RELATIVE_PATH directory on API 29 plus`() {
        assertEquals(
            "Music/夜航.mp3",
            LibraryBridgeRules.relativePath(29, "Music/", null, "夜航.mp3"),
        )
        assertEquals(
            "夜航.mp3",
            LibraryBridgeRules.relativePath(34, null, "/storage/emulated/0/Music/夜航.mp3", "夜航.mp3"),
        )
    }

    @Test
    fun `relative path derives from _data on API 26 to 28`() {
        assertEquals(
            "Music/夜航.mp3",
            LibraryBridgeRules.relativePath(28, null, "/storage/emulated/0/Music/夜航.mp3", "夜航.mp3"),
        )
        assertEquals(
            "Download/a.flac",
            LibraryBridgeRules.relativePath(26, null, "/sdcard/Download/a.flac", "a.flac"),
        )
        assertEquals(
            "Music/b.mp3",
            LibraryBridgeRules.relativePath(27, "ignored/", "/storage/self/primary/Music/b.mp3", "b.mp3"),
        )
    }

    @Test
    fun `relative path falls back to display name without a storage root`() {
        assertEquals(
            "c.mp3",
            LibraryBridgeRules.relativePath(28, null, "/mnt/expand/1234/c.mp3", "c.mp3"),
        )
        assertEquals("c.mp3", LibraryBridgeRules.relativePath(28, null, null, "c.mp3"))
        assertEquals("c.mp3", LibraryBridgeRules.relativePath(28, null, "  ", "c.mp3"))
    }

    @Test
    fun `cancellation is tracked only for active requests`() {
        assertTrue(LibraryBridgeRules.shouldTrackCancellation(setOf("scan-1"), "scan-1"))
        assertFalse(LibraryBridgeRules.shouldTrackCancellation(setOf("scan-1"), "scan-2"))
        assertFalse(LibraryBridgeRules.shouldTrackCancellation(emptySet(), "scan-1"))
    }
}
