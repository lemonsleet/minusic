package com.lemonsleet.minusic

/**
 * Pure MediaStore scan rules kept free of Android framework types for JVM
 * tests. Column names are the MediaStore.Audio.Media constants spelled out
 * so the rules can be exercised without the Android stub jar.
 */
object LibraryBridgeRules {
    /** MediaStore.Audio.Media.RELATIVE_PATH exists only from API 29. */
    const val relativePathMinSdk: Int = 29

    private const val columnRelativePath: String = "relative_path"
    private const val columnData: String = "_data"

    private val baseProjection: List<String> = listOf(
        "_id",
        "title",
        "artist",
        "artist_id",
        "album",
        "duration",
        "_display_name",
        "mime_type",
        "_size",
        "date_modified",
    )

    /**
     * Projection for scanMediaStore: RELATIVE_PATH on API 29+, the legacy
     * _data path column on API 26-28 where RELATIVE_PATH does not exist.
     */
    fun mediaStoreProjection(sdkInt: Int): Array<String> =
        (baseProjection + if (sdkInt >= relativePathMinSdk) columnRelativePath else columnData)
            .toTypedArray()

    fun usesRelativePath(sdkInt: Int): Boolean = sdkInt >= relativePathMinSdk

    /**
     * Relative path shown/stored for one MediaStore row. API 29+ joins the
     * RELATIVE_PATH directory with the display name; API 26-28 derives it
     * from the _data absolute path by stripping the shared-storage root,
     * falling back to the display name when no root matches.
     */
    fun relativePath(
        sdkInt: Int,
        relativePathColumn: String?,
        dataPath: String?,
        displayName: String,
    ): String {
        if (usesRelativePath(sdkInt)) return relativePathColumn.orEmpty() + displayName
        val path = dataPath?.trim().orEmpty()
        if (path.isEmpty()) return displayName
        val stripped = STORAGE_ROOTS.firstNotNullOfOrNull { root ->
            root.matchEntire(path)?.groupValues?.get(1)
        } ?: return displayName
        return stripped.ifEmpty { displayName }
    }

    /**
     * A cancellation is only tracked while its task is active; recording
     * one for an unknown or finished request would leak the entry forever.
     */
    fun shouldTrackCancellation(activeRequestIds: Set<String>, requestId: String): Boolean =
        requestId in activeRequestIds

    private val STORAGE_ROOTS: List<Regex> = listOf(
        Regex("^/storage/emulated/\\d+/(.*)$"),
        Regex("^/storage/self/primary/(.*)$"),
        Regex("^/sdcard/(.*)$"),
    )
}
