package com.lemonsleet.minusic

import android.app.Activity
import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private lateinit var libraryBridge: LibraryBridge
    private val pickerSession = PickerSession()
    private var pickerResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "system_permissions")
            .setMethodCallHandler { call, result ->
                if (call.method == "getSdkInt") result.success(android.os.Build.VERSION.SDK_INT)
                else result.notImplemented()
            }
        libraryBridge = LibraryBridge(this)
        libraryBridge.register(EventChannel(engine.dartExecutor.binaryMessenger, "local_music/library/events"))
        MethodChannel(engine.dartExecutor.binaryMessenger, "local_music/library")
            .setMethodCallHandler { call, result ->
                if (libraryBridge.handle(call, result)) return@setMethodCallHandler
                when (call.method) {
                    "pickAudioFiles" -> beginPicker(PickerSession.Kind.AUDIO_FILES, result)
                    "pickAudioDirectory" -> beginPicker(PickerSession.Kind.AUDIO_DIRECTORY, result)
                    "createBackupDocument" -> beginPicker(
                        PickerSession.Kind.BACKUP_CREATE,
                        result,
                        call.argument<String>("contents").orEmpty(),
                        call.argument<String>("fileName"),
                    )
                    "pickBackupDocument" -> beginPicker(PickerSession.Kind.BACKUP_OPEN, result)
                    "readBackupDocument" -> readBackupDocument(
                        call.argument<String>("uri").orEmpty(),
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun beginPicker(kind: PickerSession.Kind, result: MethodChannel.Result, contents: String? = null, fileName: String? = null) {
        when (val begin = pickerSession.begin(kind, contents)) {
            is PickerSession.Begin.Rejected -> result.error(begin.code, begin.message, null)
            is PickerSession.Begin.Launch -> {
                pickerResult = result
                try {
                    startActivityForResult(buildPickerIntent(begin.kind, fileName), begin.kind.requestCode)
                } catch (error: Exception) {
                    pickerSession.cancelActive()
                    pickerResult = null
                    result.error("picker_start_failed", error.message, null)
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
            type = "application/json"
        }
    }

    private fun readBackupDocument(rawUri: String, result: MethodChannel.Result) {
        try {
            val uri = android.net.Uri.parse(rawUri)
            contentResolver.openInputStream(uri)?.use { stream ->
                result.success(BackupDocumentOps.decode(stream))
            } ?: throw IllegalStateException("cannot open backup for reading")
        } catch (error: BackupDocumentTooLarge) {
            result.error("backup_too_large", error.message, null)
        } catch (error: Exception) {
            result.error("backup_io_error", error.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val uris = mutableListOf<String>()
        data?.clipData?.let { clip ->
            for (index in 0 until clip.itemCount) uris += clip.getItemAt(index).uri.toString()
        }
        if (uris.isEmpty()) data?.data?.let { uris += it.toString() }
        val outcome = pickerSession.finish(requestCode, resultCode == Activity.RESULT_OK, uris) ?: return
        val result = pickerResult ?: return
        pickerResult = null
        when (outcome) {
            is PickerSession.Finish.Cancelled -> when (outcome.kind) {
                PickerSession.Kind.AUDIO_FILES -> result.success(emptyList<String>())
                PickerSession.Kind.AUDIO_DIRECTORY -> result.success(null)
                else -> result.success(null)
            }
            is PickerSession.Finish.AudioUris -> deliverAudioUris(outcome, result)
            is PickerSession.Finish.BackupWrite -> deliverBackupWrite(outcome, result)
            is PickerSession.Finish.BackupOpen -> deliverBackupOpen(outcome.uri, result)
        }
    }

    private fun deliverAudioUris(outcome: PickerSession.Finish.AudioUris, result: MethodChannel.Result) {
        for (rawUri in outcome.uris) {
            try {
                contentResolver.takePersistableUriPermission(
                    android.net.Uri.parse(rawUri),
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
            } catch (_: SecurityException) {
                result.error("saf_persist_failed", "无法持久读取：$rawUri", null)
                return
            }
        }
        result.success(if (outcome.kind == PickerSession.Kind.AUDIO_FILES) outcome.uris else outcome.uris.firstOrNull())
    }

    private fun deliverBackupWrite(outcome: PickerSession.Finish.BackupWrite, result: MethodChannel.Result) {
        try {
            val uri = android.net.Uri.parse(outcome.uri)
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
            contentResolver.openOutputStream(uri, "wt")?.use { stream ->
                stream.write(BackupDocumentOps.encode(outcome.contents))
            } ?: throw IllegalStateException("cannot open backup for writing")
            result.success(uri.toString())
        } catch (error: Exception) {
            result.error("backup_io_error", error.message, null)
        }
    }

    private fun deliverBackupOpen(rawUri: String, result: MethodChannel.Result) {
        try {
            contentResolver.takePersistableUriPermission(
                android.net.Uri.parse(rawUri),
                Intent.FLAG_GRANT_READ_URI_PERMISSION,
            )
            result.success(rawUri)
        } catch (error: Exception) {
            result.error("backup_io_error", error.message, null)
        }
    }

    override fun onDestroy() {
        if (::libraryBridge.isInitialized) libraryBridge.dispose()
        super.onDestroy()
    }
}
