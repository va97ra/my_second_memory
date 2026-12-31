package com.va97ra.ezhednevnikv2

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.time.LocalDateTime
import java.time.ZoneId

/** Android holds the nearest alarm and the nearest ordinary reminder.
 * The remaining dates stay in the delivery queue, independent of the OS alarm limit. */
internal class ReminderClocks(private val context: Context) {
    private val manager = context.getSystemService(AlarmManager::class.java)

    val canSchedule: Boolean get() = Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms()

    fun refreshZone(store: ReminderStore) {
        val zone = ZoneId.systemDefault()
        var changed = false
        for (row in store.rows.values) {
            if (!row.has("local") || row.has("snooze") || row.has("fired")) continue
            val trigger = LocalDateTime.parse(row.getString("local")).atZone(zone)
                .toInstant().toEpochMilli()
            if (trigger != row.getLong("at")) {
                row.put("at", trigger)
                changed = true
            }
        }
        if (changed) store.save()
    }

    fun arm(rows: Collection<JSONObject>): Boolean {
        if (!canSchedule) return false
        for (alarm in listOf(true, false)) {
            val action = if (alarm) RING else REMIND
            val operation = PendingIntent.getBroadcast(
                context, 0,
                Intent(context, ReminderReceiver::class.java).setAction(action),
                PendingIntent.FLAG_IMMUTABLE
            )
            val at = rows.asSequence()
                .filter { !it.has("fired") && it.getBoolean("alarm") == alarm }
                .minOfOrNull { it.attempt }
            if (at == null) {
                manager.cancel(operation)
            } else if (alarm) {
                // Android's next-alarm tile opens the diary. Only the delivery
                // broadcast may ring, even when a person taps that tile early.
                val show = PendingIntent.getActivity(
                    context, 0,
                    Intent(context, MainActivity::class.java).setAction(SHOW)
                        .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                    PendingIntent.FLAG_IMMUTABLE
                )
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), operation)
            } else {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, operation)
            }
        }
        // Android 7 does not implement Notification.setTimeoutAfter.
        if (Build.VERSION.SDK_INT < 26) {
            val end = PendingIntent.getBroadcast(context, 0,
                Intent(context, ReminderReceiver::class.java).setAction(EXPIRE),
                PendingIntent.FLAG_IMMUTABLE)
            val expiry = rows.asSequence().filter { it.has("fired") && it.getBoolean("alarm") }
                .minOfOrNull { it.getLong("fired") + ALARM_DURATION }
            if (expiry == null) manager.cancel(end)
            else manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, expiry, end)
        }
        return true
    }

    companion object {
        const val ALARM_DURATION = 10 * 60_000L
        private const val EXPIRE = "com.va97ra.ezhednevnikv2.EXPIRE"
        const val RING = "com.va97ra.ezhednevnikv2.RING"
        const val REMIND = "com.va97ra.ezhednevnikv2.REMIND"
        const val SHOW = "com.va97ra.ezhednevnikv2.SHOW_ALARMS"
    }
}
