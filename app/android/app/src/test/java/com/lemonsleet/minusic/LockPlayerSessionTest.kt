package com.lemonsleet.minusic

import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LockPlayerSessionTest {
    @Test
    fun onlyForegroundOptInCanStartOneSession() {
        val session = LockPlayerSession()
        assertNull(session.begin(false, true))
        assertNull(session.begin(true, false))
        val token = session.begin(true, true)
        assertTrue(session.accepts(token))
        assertNull(session.begin(true, true))
    }

    @Test
    fun lateFrameAfterUnlockCannotRevealAnotherSession() {
        val session = LockPlayerSession()
        val old = session.begin(true, true)
        assertTrue(session.end())
        assertFalse(session.accepts(old))
        assertFalse(session.end())
        val current = session.begin(true, true)
        assertFalse(session.accepts(old))
        assertTrue(session.accepts(current))
    }
}
