package com.lemonsleet.minusic

import android.content.Context
import android.database.ContentObserver
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

internal class MediaMuteObserver(context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "minusic/media_mute")
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val resolver = context.contentResolver
    private var active = false
    private val observer = object : ContentObserver(Handler(Looper.getMainLooper())) {
        override fun onChange(selfChange: Boolean) = checkVolume()
    }

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "observe") {
                setActive(call.arguments == true)
                checkVolume()
                result.success(null)
            } else result.notImplemented()
        }
        channel.invokeMethod("attached", null)
    }

    private fun setActive(enabled: Boolean) {
        if (enabled == active) return
        if (enabled) {
            resolver.registerContentObserver(Settings.System.CONTENT_URI, true, observer)
        } else {
            resolver.unregisterContentObserver(observer)
        }
        active = enabled
    }

    private fun checkVolume() {
        if (active && audio.getStreamVolume(AudioManager.STREAM_MUSIC) == 0) {
            setActive(false)
            channel.invokeMethod("muted", null)
        }
    }

    fun dispose() {
        setActive(false)
        channel.setMethodCallHandler(null)
    }
}
