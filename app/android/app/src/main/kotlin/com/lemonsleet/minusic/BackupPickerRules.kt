package com.lemonsleet.minusic

/** Pure SAF picker rules kept free of Android framework types for JVM tests. */
object BackupPickerRules {
    const val openMimeType: String = "*/*"
    val openExtraMimeTypes: List<String> = listOf(
        "application/json",
        "text/plain",
        "application/octet-stream",
    )

/** Intersect result intent grant flags with read/write mask; 0 means do not persist. */
    fun persistableFlags(resultFlags: Int, readFlag: Int, writeFlag: Int): Int =
        resultFlags and (readFlag or writeFlag)
}
