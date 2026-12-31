package com.va97ra.ezhednevnikv2

import android.content.Intent
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal class ReminderBridge(
    private val activity: MainActivity,
    private val channel: MethodChannel
) {
    private val context = activity.applicationContext
    private var connected = false
    private var detached = false
    private var launchTarget: String? = null

    fun detach() {
        detached = true
        channel.setMethodCallHandler(null)
    }

    fun open(intent: Intent?) {
        when (intent?.action) {
            ReminderClocks.SHOW -> opened("diary:alarm-settings")
            ReminderNotification.OPEN -> ReminderReceiver.worker.execute {
                try {
                    val target = ReminderReceiver.respond(context, ReminderStore(context), intent)
                    if (target != null) activity.runOnUiThread { opened(target) }
                } catch (_: Exception) {
                    activity.runOnUiThread { opened("diary:alarm-settings") }
                }
            }
        }
    }

    private fun opened(target: String) {
        if (detached) return
        if (connected) channel.invokeMethod("openedReminder", target)
        else launchTarget = target
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "connectReminders" -> {
                connected = true
                result.success(launchTarget)
                launchTarget = null
            }
            "openReminderSetting" -> result.success(
                ReminderAccess.open(activity, call.argument("setting"), call.argument("channel"))
            )
            "pendingReminders", "changeReminders", "refreshReminders", "checkReminders" ->
                ReminderReceiver.worker.execute {
                    try {
                        result.success(run(call))
                    } catch (error: Exception) {
                        result.error("reminder_failed", error.javaClass.simpleName, null)
                    }
                }
            else -> result.notImplemented()
        }
    }

    private fun run(call: MethodCall): Any? {
        val store = ReminderStore(context)
        if (call.method == "pendingReminders") return store.pending(call.arguments as String)
        val clocks = ReminderClocks(context)
        if (call.method == "changeReminders") {
            val removed = store.change(
                requireNotNull(call.argument("source")),
                requireNotNull(call.argument("remove")),
                requireNotNull(call.argument("put"))
            )
            val notes = ReminderNotification(context)
            removed.forEach(notes::cancel)
        } else {
            store.retireDismissed(context)
            clocks.refreshZone(store)
        }
        clocks.arm(store.rows.values)
        return if (call.method == "checkReminders") {
            ReminderAccess.status(context, store, clocks)
        } else null
    }
}
