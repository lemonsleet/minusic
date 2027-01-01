package com.lemonsleet.minusic

import android.app.Activity
import android.app.WallpaperManager
import android.graphics.BitmapFactory
import android.graphics.Bitmap
import java.io.File
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {
    private var lockPlayer: LockPlayerBridge? = null
    private var muteObserver: MediaMuteObserver? = null
    private lateinit var libraryBridge: LibraryBridge
    private val pickerSession = PickerSession()
    private val backupIoExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val deleteCode = 0x4D44
    private var deleteResult: MethodChannel.Result? = null
    private var pickerResult: MethodChannel.Result? = null
    private var lastResultFlags: Int = 0

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        lockPlayer = LockPlayerBridge(this, engine.dartExecutor.binaryMessenger)
        muteObserver = MediaMuteObserver(applicationContext, engine.dartExecutor.binaryMessenger)
        MethodChannel(engine.dartExecutor.binaryMessenger, "system_permissions")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSdkInt" -> result.success(android.os.Build.VERSION.SDK_INT)
                    "getAppVersion" -> {
                        try {
                            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                info.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                info.versionCode.toLong()
                            }
                            result.success(
                                mapOf(
                                    "versionName" to info.versionName,
                                    "versionCode" to versionCode,
                                ),
                            )
                        } catch (error: Exception) {
                            result.error("version_unavailable", error.message, null)
                        }
                    }
                    "getWallpaperAccentColor" -> {
                        // WallpaperColors (API 27+); older devices fall back in Dart.
                        val colors = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                            WallpaperManager.getInstance(this)
                                .getWallpaperColors(WallpaperManager.FLAG_SYSTEM)
                        } else {
                            null
                        }
                        val primary = colors?.primaryColor?.toArgb()
                        if (primary == null) {
                            result.error("wallpaper_unavailable", "No wallpaper colors", null)
                        } else {
                            result.success(primary)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        libraryBridge = LibraryBridge(this)
        libraryBridge.register(EventChannel(engine.dartExecutor.binaryMessenger, "local_music/library/events"))
        MethodChannel(engine.dartExecutor.binaryMessenger, "local_music/library")
            .setMethodCallHandler { call, result ->
                if (libraryBridge.handle(call, result)) return@setMethodCallHandler
                when (call.method) {
                    "requestAudioDeletion" -> requestAudioDeletion(call.arguments as? List<*>, result)
                    "pickAudioFiles" -> beginPicker(PickerSession.Kind.AUDIO_FILES, result)
                    "pickAudioDirectory" -> beginPicker(PickerSession.Kind.AUDIO_DIRECTORY, result)
                    "createBackupDocument" -> beginPicker(
                        PickerSession.Kind.BACKUP_CREATE,
                        result,
                        call.argument<String>("contents").orEmpty(),
                        call.argument<String>("fileName"),
                    )
                    "pickBackupDocument" -> beginPicker(PickerSession.Kind.BACKUP_OPEN, result)
                    "pickTrackCover" -> beginPicker(PickerSession.Kind.COVER_OPEN, result)
                    "pickLyricsFile" -> beginPicker(PickerSession.Kind.LYRICS_OPEN, result)
                    "readBackupDocument" -> readBackupDocument(
                        call.argument<String>("uri").orEmpty(),
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun beginPicker(
        kind: PickerSession.Kind,
        result: MethodChannel.Result,
        contents: String? = null,
        fileName: String? = null,
    ) {
        val guarded = OnceMethodResult(result)
        when (val begin = pickerSession.begin(kind, contents)) {
            is PickerSession.Begin.Rejected -> guarded.error(begin.code, begin.message, null)
            is PickerSession.Begin.Launch -> {
                pickerResult = guarded
                try {
                    startActivityForResult(buildPickerIntent(begin.kind, fileName), begin.kind.requestCode)
                } catch (error: Exception) {
                    pickerSession.cancelActive()
                    pickerResult = null
                    guarded.error("picker_start_failed", error.message, null)
                }
            }
        }
    }

    private fun buildPickerIntent(kind: PickerSession.Kind, fileName: String?): Intent = when (kind) {
        PickerSession.Kind.AUDIO_FILES -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        PickerSession.Kind.AUDIO_DIRECTORY -> Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
        PickerSession.Kind.BACKUP_CREATE -> Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/json"
            putExtra(Intent.EXTRA_TITLE, fileName ?: "minusic-backup.json")
        }
        PickerSession.Kind.BACKUP_OPEN -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            // Many DocumentsProviders report .json as text/plain or octet-stream.
            // Accept those MIME types and let BackupCodec.validate the content (N4).
            type = BackupPickerRules.openMimeType
            putExtra(Intent.EXTRA_MIME_TYPES, BackupPickerRules.openExtraMimeTypes.toTypedArray())
        }
        PickerSession.Kind.COVER_OPEN -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
        }
        PickerSession.Kind.LYRICS_OPEN -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            // .lrc is frequently exposed as octet-stream or an unknown MIME type.
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("text/*", "text/plain", "application/octet-stream", "application/x-lrc", "application/lrc"),
            )
        }
    }

    private fun readBackupDocument(rawUri: String, result: MethodChannel.Result) {
        // Stream read/decode may hit a slow cloud DocumentsProvider; never block main (N6).
        backupIoExecutor.execute {
            try {
                val uri = Uri.parse(rawUri)
                val text = contentResolver.openInputStream(uri)?.use { stream ->
                    BackupDocumentOps.decode(stream)
                } ?: throw IllegalStateException("cannot open backup for reading")
                mainHandler.post { result.success(text) }
            } catch (error: BackupDocumentTooLarge) {
                mainHandler.post { result.error("backup_too_large", error.message, null) }
            } catch (error: Exception) {
                mainHandler.post { result.error("backup_io_error", error.message, null) }
            }
        }
    }

    private fun requestAudioDeletion(raw: List<*>?, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || !AudioDeleteRules.valid(raw)) {
            result.error("unsupported", "Expected 1–2000 MediaStore audio items on Android 11+", null)
            return
        }
        if (deleteResult != null || pickerResult != null) {
            result.error("busy", "Another system prompt is active", null)
            return
        }
        try {
            val uris = raw!!.distinct().map { Uri.parse(it as String) }
            val request = MediaStore.createDeleteRequest(contentResolver, uris)
            deleteResult = result
            startIntentSenderForResult(request.intentSender, deleteCode, null, 0, 0, 0)
        } catch (error: Exception) {
            deleteResult = null
            result.error("delete_failed", error.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == deleteCode) {
            val pending = deleteResult
            deleteResult = null
            pending?.success(resultCode == Activity.RESULT_OK)
            return
        }
        val uris = mutableListOf<String>()
        data?.clipData?.let { clip ->
            for (index in 0 until clip.itemCount) uris += clip.getItemAt(index).uri.toString()
        }
        if (uris.isEmpty()) data?.data?.let { uris += it.toString() }
        lastResultFlags = data?.flags ?: 0
        val outcome = pickerSession.finish(requestCode, resultCode == Activity.RESULT_OK, uris) ?: return
        val result = pickerResult ?: return
        pickerResult = null
        when (outcome) {
            is PickerSession.Finish.Cancelled -> when (outcome.kind) {
                PickerSession.Kind.AUDIO_FILES -> result.success(emptyList<String>())
                else -> result.success(null)
            }
            is PickerSession.Finish.AudioUris -> deliverAudioUris(outcome, result)
            is PickerSession.Finish.BackupWrite -> deliverBackupWrite(outcome, result, lastResultFlags)
            is PickerSession.Finish.BackupOpen -> deliverBackupOpen(outcome.uri, result, lastResultFlags)
            is PickerSession.Finish.CoverOpen -> deliverCover(outcome.uri, result)
            is PickerSession.Finish.LyricsOpen -> deliverLyricsOpen(outcome.uri, result, lastResultFlags)
        }
    }

    // Decode from one bounded snapshot. No persistent URI grant is necessary.
    private fun deliverCover(rawUri: String, result: MethodChannel.Result) {
        backupIoExecutor.execute {
            try {
                val uri = Uri.parse(rawUri)
                require(uri.scheme == "content" && contentResolver.getType(uri)?.startsWith("image/") == true)
                val image = File.createTempFile("cover-input-", ".tmp", cacheDir)
                val bitmap = try {
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        image.outputStream().use { output ->
                            val buffer = ByteArray(8192)
                            var total = 0
                            while (true) {
                                val count = input.read(buffer)
                                if (count < 0) break
                                total += count
                                require(total <= 32 * 1024 * 1024)
                                output.write(buffer, 0, count)
                            }
                        }
                    }
                    val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                    BitmapFactory.decodeFile(image.path, options)
                    val side = maxOf(options.outWidth, options.outHeight)
                    require(side in 1..65536)
                    options.inJustDecodeBounds = false
                    while (side / options.inSampleSize.coerceAtLeast(1) > 1536) {
                        options.inSampleSize = options.inSampleSize.coerceAtLeast(1) * 2
                    }
                    requireNotNull(BitmapFactory.decodeFile(image.path, options))
                } finally {
                    image.delete()
                }
                val preview = File.createTempFile("cover-preview-", ".jpg", cacheDir)
                try {
                    preview.outputStream().use { check(bitmap.compress(Bitmap.CompressFormat.JPEG, 92, it)) }
                } finally {
                    bitmap.recycle()
                }
                mainHandler.post { result.success(preview.path) }
            } catch (error: Exception) {
                mainHandler.post { result.error("cover_load_failed", error.message, null) }
            }
        }
    }

    private fun deliverLyricsOpen(rawUri: String, result: MethodChannel.Result, resultFlags: Int) {
        val uri = Uri.parse(rawUri)
        persistUriQuietly(uri, resultFlags)
        backupIoExecutor.execute {
            try {
                var name = "lyrics.lrc"
                try {
                    contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                        if (cursor.moveToFirst() && !cursor.isNull(0)) name = cursor.getString(0)
                    }
                } catch (_: Exception) {
                    // Display name is optional metadata; text payload is authoritative.
                }
                val text = contentResolver.openInputStream(uri)?.use { stream ->
                    LyricsDocumentOps.decode(stream)
                } ?: throw IllegalStateException("cannot open lyrics for reading")
                mainHandler.post { result.success(mapOf("name" to name, "text" to text)) }
            } catch (error: LyricsDocumentTooLarge) {
                mainHandler.post { result.error("lyrics_too_large", error.message, null) }
            } catch (error: Exception) {
                mainHandler.post { result.error("lyrics_io_error", error.message, null) }
            }
        }
    }

    private fun deliverAudioUris(outcome: PickerSession.Finish.AudioUris, result: MethodChannel.Result) {
        for (rawUri in outcome.uris) {
            try {
                contentResolver.takePersistableUriPermission(
                    Uri.parse(rawUri),
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
            } catch (_: SecurityException) {
                result.error("saf_persist_failed", "无法持久读取：$rawUri", null)
                return
            }
        }
        result.success(
            if (outcome.kind == PickerSession.Kind.AUDIO_FILES) outcome.uris
            else outcome.uris.firstOrNull(),
        )
    }

    private fun deliverBackupWrite(
        outcome: PickerSession.Finish.BackupWrite,
        result: MethodChannel.Result,
        resultFlags: Int,
    ) {
        // Write on the I/O executor with the temporary grant first; persisting the
        // grant is best-effort and must never abort a valid temporary write (N5/N6).
        backupIoExecutor.execute {
            try {
                val bytes = BackupDocumentOps.encode(outcome.contents)
                val uri = Uri.parse(outcome.uri)
                contentResolver.openOutputStream(uri, "wt")?.use { stream ->
                    stream.write(bytes)
                } ?: throw IllegalStateException("cannot open backup for writing")
                persistUriQuietly(uri, resultFlags)
                mainHandler.post { result.success(uri.toString()) }
            } catch (error: BackupDocumentTooLarge) {
                mainHandler.post { result.error("backup_too_large", error.message, null) }
            } catch (error: Exception) {
                mainHandler.post { result.error("backup_io_error", error.message, null) }
            }
        }
    }

    private fun deliverBackupOpen(rawUri: String, result: MethodChannel.Result, resultFlags: Int) {
        // Restore reads the URI immediately under the temporary grant; persistence
        // is a convenience only and must never discard a readable URI (N5).
        persistUriQuietly(Uri.parse(rawUri), resultFlags)
        result.success(rawUri)
    }

    private fun persistUriQuietly(uri: Uri, resultFlags: Int) {
        val granted = BackupPickerRules.persistableFlags(
            resultFlags,
            Intent.FLAG_GRANT_READ_URI_PERMISSION,
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
        if (granted == 0) return
        try {
            contentResolver.takePersistableUriPermission(uri, granted)
        } catch (_: Exception) {
            // Provider does not support persistence; temporary grant still applies.
        }
    }

    override fun onResume() {
        super.onResume()
        lockPlayer?.resume()
    }

    override fun onStop() {
        lockPlayer?.stop()
        super.onStop()
    }

    override fun onDestroy() {
        lockPlayer?.dispose()
        deleteResult?.success(false)
        deleteResult = null
        // Settle an abandoned picker future instead of leaving Dart waiting forever.
        val pending = pickerResult
        pickerResult = null
        if (pending != null) {
            val wasAudioFiles = pickerSession.active == PickerSession.Kind.AUDIO_FILES
            pickerSession.cancelActive()
            pending.success(if (wasAudioFiles) emptyList<String>() else null)
        }
        backupIoExecutor.shutdown()
        if (::libraryBridge.isInitialized) libraryBridge.dispose()
        muteObserver?.dispose()
        super.onDestroy()
    }
}
