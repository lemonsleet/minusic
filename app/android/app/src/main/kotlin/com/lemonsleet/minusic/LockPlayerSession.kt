package com.lemonsleet.minusic

/** A late Flutter frame must never uncover the next lock session. */
internal class LockPlayerSession {
    private var generation = 0
    private var active: Int? = null

    fun begin(enabled: Boolean, foreground: Boolean): Int? {
        if (!enabled || !foreground || active != null) return null
        active = ++generation
        return active
    }

    fun accepts(token: Any?): Boolean = active != null && token == active

    fun end(): Boolean {
        if (active == null) return false
        active = null
        return true
    }
}
