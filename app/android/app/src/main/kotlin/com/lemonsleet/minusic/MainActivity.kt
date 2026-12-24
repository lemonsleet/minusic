package com.lemonsleet.minusic

import android.app.Activity
import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private lateinit var libraryBridge: LibraryBridge
    private var pickerResult: MethodChannel.Result? = null
    private var pendingBackupContents: String? = null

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
                    "pickAudioFiles" -> pickAudioFiles(result)
                    "pickAudioDirectory" -> pickAudioDirectory(result)
                    "createBackupDocument" -> createBackupDocument(
                        call.argument<String>("fileName").orEmpty(),
                        call.argument<String>("contents").orEmpty(),
                        result,
                    )
                    "pickBackupDocument" -> pickBackupDocument(result)
                    "readBackupDocument" -> readBackupDocument(
                        call.argument<String>("uri").orEmpty(),
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun pickAudioFiles(result: MethodChannel.Result) {
        if (pickerResult != null) {
            result.error("picker_active", "Another picker is already open", null)
            return
        }
        pickerResult = result
        startActivityForResult(
            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "audio/*"
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            },
            REQUEST_FILES,
        )
    }

    private fun pickAudioDirectory(result: MethodChannel.Result) {
        if (pickerResult != null) {
            result.error("picker_active", "Another picker is already open", null)
            return
        }
        pickerResult = result
        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), REQUEST_DIRECTORY)
    }

    private fun createBackupDocument(fileName: String, contents: String, result: MethodChannel.Result) {
        if (pickerResult != null) {
            result.error("picker_active", "Another picker is already open", null)
            return
        }
        pickerResult = result
        pendingBackupContents = contents
        startActivityForResult(
            Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "application/json"
                putExtra(Intent.EXTRA_TITLE, fileName)
            },
            REQUEST_BACKUP_CREATE,
        )
    }

    private fun pickBackupDocument(result: MethodChannel.Result) {
        if (pickerResult != null) {
            result.error("picker_active", "Another picker is already open", null)
            return
        }
        pickerResult = result
        startActivityForResult(
            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "application/json"
            },
            REQUEST_BACKUP_OPEN,
        )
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
        val result = pickerResult ?: return
        if (requestCode == REQUEST_BACKUP_CREATE || requestCode == REQUEST_BACKUP_OPEN) {
            pickerResult = null
            handleBackupResult(requestCode, resultCode, data, result)
            return
        }
        if (requestCode != REQUEST_FILES && requestCode != REQUEST_DIRECTORY) return
        pickerResult = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(if (requestCode == REQUEST_FILES) emptyList<String>() else null)
            return
        }
        val uris = mutableListOf<String>()
        data.clipData?.let { clip ->
            for (index in 0 until clip.itemCount) uris += clip.getItemAt(index).uri.toString()
        }
        if (uris.isEmpty()) data.data?.let { uris += it.toString() }
        for (rawUri in uris) {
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
        result.success(if (requestCode == REQUEST_FILES) uris else uris.firstOrNull())
    }

    private fun handleBackupResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
        result: MethodChannel.Result,
    ) {
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pendingBackupContents = null
            result.success(null)
            return
        }
        try {
            if (requestCode == REQUEST_BACKUP_CREATE) {
                val contents = pendingBackupContents.orEmpty()
                pendingBackupContents = null
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                )
                contentResolver.openOutputStream(uri, "wt")?.use { stream ->
                    stream.write(BackupDocumentOps.encode(contents))
                } ?: throw IllegalStateException("cannot open backup for writing")
                result.success(uri.toString())
            } else {
                contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                result.success(uri.toString())
            }
        } catch (error: BackupDocumentTooLarge) {
            result.error("backup_too_large", error.message, null)
        } catch (error: Exception) {
            result.error("backup_io_error", error.message, null)
        }
    }

    override fun onDestroy() {
        if (::libraryBridge.isInitialized) libraryBridge.dispose()
        super.onDestroy()
    }

    private companion object {
        const val REQUEST_FILES = 4101
        const val REQUEST_DIRECTORY = 4102
        const val REQUEST_BACKUP_CREATE = 4103
        const val REQUEST_BACKUP_OPEN = 4104
    }
}
