package com.lemonsleet.minusic

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.graphics.Bitmap
import android.os.Build
import android.util.Size
import java.io.File
import java.security.MessageDigest

/** Embedded tags win; MediaStore fields remain only as fallback values. */
class MetadataReader(private val context: Context) {
    fun read(uri: Uri, fallback: MutableMap<String, Any?>): MutableMap<String, Any?> {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, uri)
            fallback["embeddedTitle"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)
            fallback["embeddedArtist"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)
            fallback["embeddedAlbum"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM)
            fallback["embeddedDurationMs"] =
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
            val embedded = retriever.embeddedPicture
            if (embedded != null) {
                fallback["artworkRef"] = cacheArtwork(uri, embedded)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                try {
                    val bitmap = context.contentResolver.loadThumbnail(uri, Size(144, 144), null)
                    val output = java.io.ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 88, output)
                    fallback["artworkRef"] = cacheArtwork(uri, output.toByteArray())
                } catch (_: Exception) {
                }
            }
        } catch (_: Exception) {
            // A missing or damaged tag does not discard the playable MediaStore entry.
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
        try {
            fallback["rawGenres"] = RawTagReader.readGenres(context, uri)
        } catch (_: Exception) {
            fallback["rawGenres"] = emptyList<String>()
        }
        return fallback
    }

    private fun cacheArtwork(uri: Uri, bytes: ByteArray): String {
        val directory = File(context.cacheDir, "artwork").apply { mkdirs() }
        val digest = MessageDigest.getInstance("SHA-256")
            .digest(uri.toString().toByteArray() + bytes)
        val name = digest.joinToString("") { "%02x".format(it) }
        return File(directory, "$name.image").apply { writeBytes(bytes) }.absolutePath
    }
}
