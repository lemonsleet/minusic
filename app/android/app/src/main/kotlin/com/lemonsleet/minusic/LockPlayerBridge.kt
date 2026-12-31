package com.lemonsleet.minusic

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.os.Build
import android.os.PowerManager
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

internal class LockPlayerBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "minusic/lock_player")
    private val keyguard = activity.getSystemService(KeyguardManager::class.java)
    private val power = activity.getSystemService(PowerManager::class.java)
    private var enabled = false
    private var foreground = false
    private val session = LockPlayerSession()
    private var cover: View? = null

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_OFF -> show()
                Intent.ACTION_SCREEN_ON -> if (!keyguard.isKeyguardLocked) hide()
                Intent.ACTION_USER_PRESENT -> hide()
            }
        }
    }

    init {
        activity.registerReceiver(receiver, IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        })
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "enable" -> {
                    enabled = call.arguments == true
                    if (!enabled) hide()
                }
                "ready" -> if (session.accepts(call.arguments)) {
                    cover?.postOnAnimation {
                        if (session.accepts(call.arguments)) removeCover()
                    }
                }
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
        channel.invokeMethod("attached", null)
    }

    fun resume() {
        foreground = true
        if (power.isInteractive && !keyguard.isKeyguardLocked) hide()
    }

    fun stop() {
        if (!power.isInteractive) show()
        foreground = false
    }

    private fun show() {
        val token = session.begin(enabled, foreground) ?: return
        // Keep private routes covered until the restricted player has rendered.
        cover = View(activity).apply {
            setBackgroundColor(Color.BLACK)
            isClickable = true
            activity.addContentView(this, ViewGroup.LayoutParams(-1, -1))
        }
        channel.invokeMethod("locked", token)
        showAboveKeyguard(true)
    }

    private fun hide() {
        if (!session.end()) return
        showAboveKeyguard(false)
        removeCover()
        channel.invokeMethod("unlocked", null)
    }

    private fun removeCover() {
        cover?.let { (it.parent as? ViewGroup)?.removeView(it) }
        cover = null
    }

    @Suppress("DEPRECATION")
    private fun showAboveKeyguard(show: Boolean) {
        if (Build.VERSION.SDK_INT >= 27) activity.setShowWhenLocked(show)
        else if (show) activity.window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
        else activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
    }

    fun dispose() {
        hide()
        activity.unregisterReceiver(receiver)
        channel.setMethodCallHandler(null)
    }
}
