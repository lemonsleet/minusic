package com.lemonsleet.minusic

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test
import java.io.ByteArrayInputStream

class ContentHasherTest {
    @Test
    fun `identical audio bytes share identity across sources`() {
        val bytes = "same-audio".toByteArray()

        val mediaStore = ContentHasher.identity(ByteArrayInputStream(bytes))
        val saf = ContentHasher.identity(ByteArrayInputStream(bytes))

        assertEquals(mediaStore.first, saf.first)
        assertEquals(mediaStore.second, saf.second)
    }

    @Test
    fun `different recordings do not share identity`() {
        val first = ContentHasher.identity(ByteArrayInputStream("first".toByteArray()))
        val second = ContentHasher.identity(ByteArrayInputStream("second".toByteArray()))

        assertNotEquals(first.first, second.first)
    }
}
