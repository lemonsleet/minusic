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

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val result = pickerResult ?: return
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

    override fun onDestroy() {
        if (::libraryBridge.isInitialized) libraryBridge.dispose()
        super.onDestroy()
    }

    private companion object {
        const val REQUEST_FILES = 4101
        const val REQUEST_DIRECTORY = 4102
    }
}
