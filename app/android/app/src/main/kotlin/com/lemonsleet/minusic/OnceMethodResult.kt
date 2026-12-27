package com.lemonsleet.minusic

import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/** Ensures picker cancellation, destruction and late I/O never reply twice. */
class OnceMethodResult(private val delegate: MethodChannel.Result) : MethodChannel.Result {
    private val completed = AtomicBoolean(false)

    override fun success(result: Any?) {
        if (completed.compareAndSet(false, true)) delegate.success(result)
    }

    override fun error(code: String, message: String?, details: Any?) {
        if (completed.compareAndSet(false, true)) delegate.error(code, message, details)
    }

    override fun notImplemented() {
        if (completed.compareAndSet(false, true)) delegate.notImplemented()
    }
}
