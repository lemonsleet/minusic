package com.lemonsleet.minusic

internal object AudioDeleteRules {
    // The scanner only emits EXTERNAL_CONTENT_URI with a numeric item ID.
    private val audio = Regex("content://media/external/audio/media/[0-9]+")

    fun valid(items: List<*>?): Boolean =
        items != null && items.size in 1..2000 && items.all { it is String && audio.matches(it) }
}
