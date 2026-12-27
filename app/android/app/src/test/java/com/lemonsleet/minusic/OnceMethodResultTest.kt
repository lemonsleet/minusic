package com.lemonsleet.minusic

import io.flutter.plugin.common.MethodChannel
import org.junit.Assert.assertEquals
import org.junit.Test

class OnceMethodResultTest {
    private class RecordingResult : MethodChannel.Result {
        val calls = mutableListOf<String>()
        override fun success(result: Any?) { calls.add("success:$result") }
        override fun error(code: String, message: String?, details: Any?) { calls.add("error:$code") }
        override fun notImplemented() { calls.add("notImplemented") }
    }

    @Test
    fun `destroy cancel followed by late io completion only replies once`() {
        val target = RecordingResult()
        val once = OnceMethodResult(target)
        once.success(null)
        once.success(mapOf("text" to "late"))
        once.error("late", "late", null)
        assertEquals(listOf("success:null"), target.calls)
    }
}
