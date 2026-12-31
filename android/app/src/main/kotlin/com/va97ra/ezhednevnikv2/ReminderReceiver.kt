package com.va97ra.ezhednevnikv2

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import java.util.concurrent.Executors

/** Delivery must also work with no activity or Flutter engine running. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        val pending = goAsync()
        val wake = app.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Diary:reminder")
        wake.acquire(9000L)
        worker.execute {
            try {
                val store = ReminderStore(app)
                when (intent.action) {
                    ReminderNotification.STOP, ReminderNotification.SNOOZE ->
                        respond(app, store, intent)
                    ReminderClocks.RING, ReminderClocks.REMIND, RETRY ->
                        deliver(app, store)
                    else -> {
                        val clocks = ReminderClocks(app)
                        store.retireDismissed(app)
                        clocks.refreshZone(store)
                        clocks.arm(store.rows.values)
                    }
                }
            } catch (_: Exception) {
                // One bounded retry for e.g. temporarily unavailable key storage.
                if (intent.action != RETRY) retry(app)
            } finally {
                if (wake.isHeld) wake.release()
                pending.finish()
            }
        }
    }

    private fun retry(app: Context) {
        val op = PendingIntent.getBroadcast(app, 0,
            Intent(app, ReminderReceiver::class.java).setAction(RETRY), PendingIntent.FLAG_IMMUTABLE)
        app.getSystemService(AlarmManager::class.java).setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + 30_000L, op)
    }

    private fun deliver(app: Context, store: ReminderStore) {
        val clocks = ReminderClocks(app)
        val notifications = ReminderNotification(app)
        val now = System.currentTimeMillis()
        var changed = false
        try {
            store.retireDismissed(app)
            for (row in store.rows.values.sortedBy { it.attempt }) {
                if (row.has("fired") || row.attempt > now) continue
                changed = true
                // Avoid ringing a batch of obsolete alarms after a clock jump.
                if (now - row.due > MAX_LATENESS) {
                    store.markMissed(row)
                    continue
                }
                // A launch intent can also reach the exported launcher from
                // another app. Only a current notification can consume a row.
                row.put("ticket", java.util.UUID.randomUUID().toString())
                row.put("fired", now)
                try {
                    if (!notifications.show(row, clocks.canSchedule)) store.markMissed(row)
                    row.remove("retryAt")
                } catch (_: Exception) {
                    // One failed notification must not re-arm an already due
                    // AlarmClock or keep other alarms from being delivered.
                    row.remove("fired")
                    row.remove("ticket")
                    if (row.has("retryAt")) store.markMissed(row)
                    else row.put("retryAt", now + 30_000L)
                }
            }
        } finally {
            try {
                if (changed) store.save()
            } finally {
                // A full disk must not leave the following alarms unarmed.
                clocks.arm(store.rows.values)
            }
        }
    }

    companion object {
        internal val worker = Executors.newSingleThreadExecutor()
        private const val RETRY = "com.va97ra.ezhednevnikv2.RETRY"
        private const val MAX_LATENESS = 10 * 60_000L
        private const val SNOOZE = 5 * 60_000L

        internal fun respond(context: Context, store: ReminderStore, intent: Intent): String? {
            val data = intent.data ?: return null
            if (data.scheme != "diary-reminder" || data.authority != "local") return null
            val path = data.pathSegments
            if (path.size != 2) return null
            val key = path[0]
            val row = store.rows[key] ?: return null
            if (!row.has("fired") || !row.has("ticket") || row.getString("ticket") != path[1]) return null
            val clocks = ReminderClocks(context)
            if (intent.action == ReminderNotification.SNOOZE) {
                if (!clocks.canSchedule || !row.getBoolean("alarm")) return null
                row.remove("fired")
                row.remove("ticket")
                row.put("snooze", System.currentTimeMillis() + SNOOZE)
            } else {
                store.rows.remove(key)
            }
            store.save()
            try {
                clocks.arm(store.rows.values)
            } finally {
                ReminderNotification(context).cancel(key)
            }
            return row.optString("itemId").ifBlank { "diary:alarm-settings" }
        }
    }
}
