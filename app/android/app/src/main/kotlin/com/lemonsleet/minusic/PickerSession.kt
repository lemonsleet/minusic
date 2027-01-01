package com.lemonsleet.minusic

/**
 * Pure single-flight picker state machine shared by audio and backup SAF pickers.
 * Kept free of Android framework types so dispatch, cancellation, re-entrancy and
 * result routing are unit-testable on the JVM. MainActivity only executes intents
 * and ContentResolver I/O for the returned outcome.
 */
class PickerSession {
    enum class Kind(val requestCode: Int) {
        AUDIO_FILES(4101),
        AUDIO_DIRECTORY(4102),
        BACKUP_CREATE(4103),
        BACKUP_OPEN(4104),
        LYRICS_OPEN(4105),
        COVER_OPEN(4106),
        ;

        companion object {
            fun forRequestCode(code: Int): Kind? = values().firstOrNull { it.requestCode == code }
        }
    }

    sealed class Begin {
        data class Launch(val kind: Kind) : Begin()
        data class Rejected(val code: String, val message: String) : Begin()
    }

    sealed class Finish {
        data class Cancelled(val kind: Kind) : Finish()
        data class AudioUris(val kind: Kind, val uris: List<String>) : Finish()
        data class BackupWrite(val uri: String, val contents: String) : Finish()
        data class BackupOpen(val uri: String) : Finish()
        data class CoverOpen(val uri: String) : Finish()
        data class LyricsOpen(val uri: String) : Finish()
    }

    var active: Kind? = null
        private set
    private var backupContents: String? = null

    fun begin(kind: Kind, contents: String? = null): Begin {
        if (active != null) return Begin.Rejected("picker_active", "Another picker is already open")
        active = kind
        backupContents = if (kind == Kind.BACKUP_CREATE) contents.orEmpty() else null
        return Begin.Launch(kind)
    }

    fun cancelActive() {
        active = null
        backupContents = null
    }

    /** Returns null when [requestCode] does not belong to the active picker. */
    fun finish(requestCode: Int, ok: Boolean, uris: List<String>): Finish? {
        val kind = active ?: return null
        if (kind.requestCode != requestCode) return null
        active = null
        val contents = backupContents
        backupContents = null
        val first = uris.firstOrNull()
        if (!ok || first == null) return Finish.Cancelled(kind)
        return when (kind) {
            Kind.AUDIO_FILES, Kind.AUDIO_DIRECTORY -> Finish.AudioUris(kind, uris)
            Kind.BACKUP_CREATE -> Finish.BackupWrite(first, contents.orEmpty())
            Kind.BACKUP_OPEN -> Finish.BackupOpen(first)
            Kind.COVER_OPEN -> Finish.CoverOpen(first)
            Kind.LYRICS_OPEN -> Finish.LyricsOpen(first)
        }
    }
}
