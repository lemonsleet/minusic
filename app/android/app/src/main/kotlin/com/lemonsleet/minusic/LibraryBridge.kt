package com.lemonsleet.minusic

import android.content.ContentUris
import android.database.ContentObserver
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

class LibraryBridge(private val activity: MainActivity) {
    private val executor = Executors.newSingleThreadExecutor()
    private val cancelled = ConcurrentHashMap.newKeySet<String>()
    private val active = ConcurrentHashMap.newKeySet<String>()
    private val metadataReader = MetadataReader(activity)
    private var events: EventChannel.EventSink? = null
    private val observer = object : ContentObserver(Handler(Looper.getMainLooper())) {
        override fun onChange(selfChange: Boolean) {
            events?.success(mapOf("type" to "mediaStoreChanged"))
        }
    }

    fun register(eventChannel: EventChannel) {
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                events = sink
            }

            override fun onCancel(arguments: Any?) {
                events = null
            }
        })
        activity.contentResolver.registerContentObserver(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, true, observer,
        )
    }

    fun handle(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result): Boolean {
        val requestId = call.argument<String>("requestId")
        when (call.method) {
            "scanAll", "importSaf", "retryFailures", "cancelScan" -> Unit
            else -> return false
        }
        if (requestId == null) {
            // Reply exactly once: never fall through to result.success.
            result.error("invalid_request", "requestId required", null)
            return true
        }
        when (call.method) {
            "scanAll" -> start(requestId) { scanMediaStore(requestId) }
            "importSaf", "retryFailures" -> {
                val uris = call.argument<List<String>>("uris").orEmpty()
                start(requestId) { scanSaf(requestId, uris) }
            }
            "cancelScan" -> {
                if (LibraryBridgeRules.shouldTrackCancellation(active, requestId)) {
                    cancelled += requestId
                }
            }
        }
        result.success(null)
        return true
    }

    fun dispose() {
        cancelled += active
        activity.contentResolver.unregisterContentObserver(observer)
        executor.shutdownNow()
    }

    private fun start(requestId: String, work: () -> Unit) {
        cancelled -= requestId
        active += requestId
        executor.execute {
            try {
                work()
            } catch (error: Throwable) {
                emit(failure(requestId, "", error.message ?: error.javaClass.simpleName, 0, null))
                emit(complete(requestId, 0, null, cancelled.contains(requestId), false))
            } finally {
                active -= requestId
                // The task is over: its cancellation marker must not leak
                // into a later scan that reuses the same requestId.
                cancelled -= requestId
            }
        }
    }

    // DATA is the pre-API-29 fallback column; see LibraryBridgeRules.
    @Suppress("DEPRECATION")
    private fun scanMediaStore(requestId: String) {
        val genreByAudio = readMediaStoreGenres()
        // RELATIVE_PATH only exists on API 29+; API 26-28 fall back to the
        // legacy _data path column (see LibraryBridgeRules).
        val sdkInt = Build.VERSION.SDK_INT
        val projection = LibraryBridgeRules.mediaStoreProjection(sdkInt)
        activity.contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            MediaStore.Audio.Media.TITLE + " COLLATE NOCASE ASC",
        )?.use { cursor ->
            val total = cursor.count
            var processed = 0
            val batch = mutableListOf<Map<String, Any?>>()
            while (cursor.moveToNext() && !cancelled.contains(requestId)) {
                val id = cursor.long(MediaStore.Audio.Media._ID) ?: continue
                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
                processed += 1
                try {
                    val displayName = cursor.string(MediaStore.Audio.Media.DISPLAY_NAME) ?: "$id"
                    val relative = LibraryBridgeRules.relativePath(
                        sdkInt = sdkInt,
                        relativePathColumn = if (LibraryBridgeRules.usesRelativePath(sdkInt)) {
                            cursor.string(MediaStore.Audio.Media.RELATIVE_PATH)
                        } else {
                            null
                        },
                        dataPath = if (LibraryBridgeRules.usesRelativePath(sdkInt)) {
                            null
                        } else {
                            cursor.string(MediaStore.Audio.Media.DATA)
                        },
                        displayName = displayName,
                    )
                    val (identityKey, contentHash) = activity.contentResolver.openInputStream(uri)!!.use {
                        ContentHasher.identity(it)
                    }
                    val item = mutableMapOf<String, Any?>(
                        "sourceId" to "media-store",
                        "sourceType" to "mediaStore",
                        "sourceUri" to MediaStore.Audio.Media.EXTERNAL_CONTENT_URI.toString(),
                        "sourceName" to "设备音频",
                        "externalId" to id.toString(),
                        "identityKey" to identityKey,
                        "contentHash" to contentHash,
                        "uri" to uri.toString(),
                        "relativePath" to relative,
                        "sizeBytes" to cursor.long(MediaStore.Audio.Media.SIZE),
                        "mtimeMs" to cursor.long(MediaStore.Audio.Media.DATE_MODIFIED)?.times(1000),
                        "mediaTitle" to cursor.string(MediaStore.Audio.Media.TITLE),
                        "mediaArtist" to cursor.string(MediaStore.Audio.Media.ARTIST),
                        "artistId" to cursor.long(MediaStore.Audio.Media.ARTIST_ID)?.toString(),
                        "albumName" to cursor.string(MediaStore.Audio.Media.ALBUM),
                        "durationMs" to cursor.long(MediaStore.Audio.Media.DURATION),
                        "mimeType" to cursor.string(MediaStore.Audio.Media.MIME_TYPE),
                        "mediaGenre" to genreByAudio[id],
                    )
                    batch += metadataReader.read(uri, item)
                    if (batch.size >= 25) {
                        emit(batch(requestId, batch.toList(), processed, total))
                        batch.clear()
                    }
                } catch (error: Exception) {
                    emit(
                        failure(
                            requestId,
                            uri.toString(),
                            error.message ?: "读取失败",
                            processed,
                            total,
                            "media-store:$id",
                        ),
                    )
                }
            }
            if (batch.isNotEmpty()) emit(batch(requestId, batch, processed, total))
            emit(complete(requestId, processed, total, cancelled.contains(requestId), !cancelled.contains(requestId)))
        } ?: emit(complete(requestId, 0, null, cancelled.contains(requestId), false))
    }

    private fun scanSaf(requestId: String, uris: List<String>) {
        var processed = 0
        for (rawUri in uris) {
            if (cancelled.contains(requestId)) break
            val uri = Uri.parse(rawUri)
            val sourceId = "saf:${sha256(rawUri)}"
            val source = mapOf(
                "sourceId" to sourceId,
                "sourceType" to "saf",
                "sourceUri" to rawUri,
                "sourceName" to "手动来源",
            )
            if (DocumentsContract.isTreeUri(uri)) {
                processed = scanTree(requestId, uri, source, processed)
            } else {
                processed += 1
                readSafDocument(requestId, uri, uri, source, processed)?.let { item ->
                    emit(batch(requestId, listOf(item), processed, null))
                }
            }
        }
        emit(complete(requestId, processed, null, cancelled.contains(requestId), !cancelled.contains(requestId)))
    }

    private fun scanTree(
        requestId: String,
        treeUri: Uri,
        source: Map<String, Any?>,
        initialProcessed: Int,
    ): Int {
        var processed = initialProcessed
        val pending = ArrayDeque<Uri>()
        pending.add(treeUri)
        while (pending.isNotEmpty() && !cancelled.contains(requestId)) {
            val parent = pending.removeFirst()
            val documentId = DocumentsContract.getDocumentId(parent)
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, documentId)
            val childrenCursor = activity.contentResolver.query(
                children,
                arrayOf(
                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                    DocumentsContract.Document.COLUMN_MIME_TYPE,
                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                ),
                null,
                null,
                null,
            ) ?: throw IllegalStateException("无法读取来源目录")
            childrenCursor.use { cursor ->
                while (cursor.moveToNext() && !cancelled.contains(requestId)) {
                    val childId = cursor.string(DocumentsContract.Document.COLUMN_DOCUMENT_ID) ?: continue
                    val child = DocumentsContract.buildDocumentUriUsingTree(treeUri, childId)
                    val mime = cursor.string(DocumentsContract.Document.COLUMN_MIME_TYPE).orEmpty()
                    val name = cursor.string(DocumentsContract.Document.COLUMN_DISPLAY_NAME).orEmpty()
                    if (mime == DocumentsContract.Document.MIME_TYPE_DIR) pending.add(child)
                    else if (mime.startsWith("audio/") || hasAudioExtension(name)) {
                        processed += 1
                        readSafDocument(requestId, child, treeUri, source, processed)?.let { item ->
                            emit(batch(requestId, listOf(item), processed, null))
                        }
                    }
                }
            }
        }
        return processed
    }

    private fun readSafDocument(
        requestId: String,
        uri: Uri,
        sourceUri: Uri,
        source: Map<String, Any?>,
        processed: Int,
    ): Map<String, Any?>? {
        val sourceId = source["sourceId"] as String
        val documentId = try {
            DocumentsContract.getDocumentId(uri)
        } catch (_: Exception) {
            uri.toString()
        }
        val fileId = "$sourceId:$documentId"
        return try {
            val item = mutableMapOf<String, Any?>()
            item += source
            val documentCursor = activity.contentResolver.query(
                uri,
                arrayOf(
                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                    DocumentsContract.Document.COLUMN_MIME_TYPE,
                    DocumentsContract.Document.COLUMN_SIZE,
                    DocumentsContract.Document.COLUMN_LAST_MODIFIED,
                ),
                null,
                null,
                null,
            )
            if (documentCursor == null) {
                emit(failure(requestId, uri.toString(), "无法读取文件", processed, null, fileId))
                return null
            }
            documentCursor.use { cursor ->
                if (!cursor.moveToFirst()) {
                    emit(failure(requestId, uri.toString(), "文件不存在或无法读取", processed, null, fileId))
                    return null
                }
                val rowDocumentId = cursor.string(DocumentsContract.Document.COLUMN_DOCUMENT_ID) ?: documentId
                val name = cursor.string(DocumentsContract.Document.COLUMN_DISPLAY_NAME) ?: "audio"
                item["externalId"] = rowDocumentId
                val (identityKey, contentHash) = activity.contentResolver.openInputStream(uri)!!.use {
                    ContentHasher.identity(it)
                }
                item["identityKey"] = identityKey
                item["contentHash"] = contentHash
                item["relativePath"] = name
                item["sizeBytes"] = cursor.long(DocumentsContract.Document.COLUMN_SIZE)
                item["mtimeMs"] = cursor.long(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
                item["mimeType"] = cursor.string(DocumentsContract.Document.COLUMN_MIME_TYPE)
                item["mediaTitle"] = name.substringBeforeLast('.')
            }
            item["uri"] = uri.toString()
            metadataReader.read(uri, item)
        } catch (error: Exception) {
            emit(failure(requestId, uri.toString(), error.message ?: "读取失败", processed, null, fileId))
            null
        }
    }

    private fun emit(event: Map<String, Any?>) {
        activity.runOnUiThread { events?.success(event) }
    }

    private fun batch(requestId: String, items: List<Map<String, Any?>>, processed: Int, total: Int?) =
        mapOf(
            "type" to "batch",
            "requestId" to requestId,
            "items" to items,
            "processedCount" to processed,
            "totalCount" to total,
        )

    private fun failure(
        requestId: String,
        uri: String,
        reason: String,
        processed: Int,
        total: Int?,
        fileId: String? = null,
    ) =
        mapOf(
            "type" to "failure",
            "requestId" to requestId,
            "uri" to uri,
            "reason" to reason,
            "processedCount" to processed,
            "totalCount" to total,
            "fileId" to fileId,
        )

    private fun complete(
        requestId: String,
        processed: Int,
        total: Int?,
        isCancelled: Boolean,
        isSuccessful: Boolean,
    ) =
        mapOf(
            "type" to "complete",
            "requestId" to requestId,
            "processedCount" to processed,
            "totalCount" to total,
            "isCancelled" to isCancelled,
            "isSuccessful" to isSuccessful,
        )

    private fun hasAudioExtension(name: String): Boolean =
        listOf("mp3", "flac", "wav", "m4a", "aac", "ogg", "opus").any {
            name.endsWith(".$it", true)
        }

    private fun sha256(value: String): String = MessageDigest.getInstance("SHA-256")
        .digest(value.toByteArray())
        .joinToString("") { "%02x".format(it) }

    private fun readMediaStoreGenres(): Map<Long, String> {
        val result = HashMap<Long, String>()
        try {
            activity.contentResolver.query(
                MediaStore.Audio.Genres.EXTERNAL_CONTENT_URI,
                arrayOf(MediaStore.Audio.Genres._ID, MediaStore.Audio.Genres.NAME),
                null,
                null,
                null,
            )?.use { genres ->
                val idIndex = genres.getColumnIndexOrThrow(MediaStore.Audio.Genres._ID)
                val nameIndex = genres.getColumnIndexOrThrow(MediaStore.Audio.Genres.NAME)
                while (genres.moveToNext()) {
                    val genreId = genres.getLong(idIndex)
                    val name = genres.getString(nameIndex) ?: continue
                    val members = MediaStore.Audio.Genres.Members.getContentUri("external", genreId)
                    activity.contentResolver.query(
                        members,
                        arrayOf(MediaStore.Audio.Genres.Members.AUDIO_ID),
                        null,
                        null,
                        null,
                    )?.use { audio ->
                        val audioIndex = audio.getColumnIndexOrThrow(
                            MediaStore.Audio.Genres.Members.AUDIO_ID,
                        )
                        while (audio.moveToNext()) {
                            result.putIfAbsent(audio.getLong(audioIndex), name)
                        }
                    }
                }
            }
        } catch (_: Exception) {
        }
        return result
    }

    private fun Cursor.string(column: String): String? {
        val index = getColumnIndex(column)
        return if (index < 0 || isNull(index)) null else getString(index)
    }

    private fun Cursor.long(column: String): Long? {
        val index = getColumnIndex(column)
        return if (index < 0 || isNull(index)) null else getLong(index)
    }
}
