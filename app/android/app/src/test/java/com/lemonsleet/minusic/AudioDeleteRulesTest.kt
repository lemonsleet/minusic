package com.lemonsleet.minusic

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AudioDeleteRulesTest {
    private val item = "content://media/external/audio/media/7"

    @Test fun acceptsOnlyIndividualScannedAudioFiles() {
        assertTrue(AudioDeleteRules.valid(listOf(item)))
        for (bad in listOf(null, 3, "file:///a", item + "?x", item.replace("audio", "images"),
            "content://media/external/audio/media")) {
            assertFalse(AudioDeleteRules.valid(listOf(item, bad)))
        }
    }

    @Test fun rejectsEmptyOrOversizedRequests() {
        assertFalse(AudioDeleteRules.valid(emptyList<String>()))
        assertFalse(AudioDeleteRules.valid(List(2001) { item }))
    }
}
