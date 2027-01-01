package com.lemonsleet.minusic

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PickerSessionTest {
    @Test
    fun `cover selection handles cancellation and returns only the first image`() {
        val session = PickerSession()
        val kind = PickerSession.Kind.COVER_OPEN
        session.begin(kind)
        assertEquals(PickerSession.Finish.Cancelled(kind), session.finish(kind.requestCode, false, emptyList()))
        session.begin(kind)
        assertEquals(PickerSession.Finish.CoverOpen("content://a"),
            session.finish(kind.requestCode, true, listOf("content://a", "content://b")))
        assertNull(session.active)
    }

    @Test
    fun `a second picker while one is open is rejected without clobbering the first`() {
        val session = PickerSession()
        assertTrue(session.begin(PickerSession.Kind.BACKUP_CREATE, "{\"a\":1}") is PickerSession.Begin.Launch)
        val second = session.begin(PickerSession.Kind.BACKUP_OPEN)
        assertTrue(second is PickerSession.Begin.Rejected)
        assertEquals("picker_active", (second as PickerSession.Begin.Rejected).code)
        assertEquals(PickerSession.Kind.BACKUP_CREATE, session.active)

        val finish = session.finish(PickerSession.Kind.BACKUP_CREATE.requestCode, true, listOf("content://out"))
        assertEquals("{\"a\":1}", (finish as PickerSession.Finish.BackupWrite).contents)
        assertNull(session.active)
    }

    @Test
    fun `unrelated activity result does not clear an active picker`() {
        val session = PickerSession()
        session.begin(PickerSession.Kind.AUDIO_FILES)
        assertNull(session.finish(PickerSession.Kind.BACKUP_OPEN.requestCode, true, listOf("content://x")))
        assertEquals(PickerSession.Kind.AUDIO_FILES, session.active)
    }

    @Test
    fun `cancel clears the active picker and preserves kind-specific cancel routing`() {
        val session = PickerSession()
        for (kind in PickerSession.Kind.values()) {
            session.begin(kind, "payload")
            val outcome = session.finish(kind.requestCode, false, emptyList())
            assertTrue(outcome is PickerSession.Finish.Cancelled)
            assertEquals(kind, (outcome as PickerSession.Finish.Cancelled).kind)
            assertNull(session.active)
        }
    }

    @Test
    fun `ok result without uri is treated as cancelled and backup open returns uri`() {
        val session = PickerSession()
        session.begin(PickerSession.Kind.BACKUP_OPEN)
        assertTrue(session.finish(PickerSession.Kind.BACKUP_OPEN.requestCode, true, emptyList()) is PickerSession.Finish.Cancelled)
        session.begin(PickerSession.Kind.BACKUP_OPEN)
        val picked = session.finish(PickerSession.Kind.BACKUP_OPEN.requestCode, true, listOf("content://doc/1"))
        assertEquals("content://doc/1", (picked as PickerSession.Finish.BackupOpen).uri)
    }

    @Test
    fun `cancelActive releases a picker whose launch failed so the next picker can start`() {
        val session = PickerSession()
        session.begin(PickerSession.Kind.BACKUP_CREATE, "payload")
        session.cancelActive()
        assertNull(session.active)
        assertNull(session.finish(PickerSession.Kind.BACKUP_CREATE.requestCode, true, listOf("content://stale")))
        assertTrue(session.begin(PickerSession.Kind.BACKUP_OPEN) is PickerSession.Begin.Launch)
    }

    @Test
    fun `lyrics open picker routes selected uri and cancel distinctly`() {
        val session = PickerSession()
        assertTrue(session.begin(PickerSession.Kind.LYRICS_OPEN) is PickerSession.Begin.Launch)
        val picked = session.finish(PickerSession.Kind.LYRICS_OPEN.requestCode, true, listOf("content://lyrics/1"))
        assertEquals("content://lyrics/1", (picked as PickerSession.Finish.LyricsOpen).uri)
        assertNull(session.active)

        session.begin(PickerSession.Kind.LYRICS_OPEN)
        val cancelled = session.finish(PickerSession.Kind.LYRICS_OPEN.requestCode, false, emptyList())
        assertEquals(PickerSession.Kind.LYRICS_OPEN, (cancelled as PickerSession.Finish.Cancelled).kind)
    }
}
