package com.va97ra.ezhednevnikv2

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDateTime
import java.time.ZoneId

/**
 * The 1.2.x plugin persisted one-shot zoned requests, including every shift.
 * This adapter runs only on the reminder worker, including before diary PIN
 * entry. It does not open SQLite, start Flutter or touch displayed alerts.
 */
internal class LegacyReminders(private val context: Context) {
    private val prefs = context.getSharedPreferences(CACHE, Context.MODE_PRIVATE)

    fun transfer(store: ReminderStore) {
        val raw = prefs.getString(CACHE, null) ?: return
        if (raw == "[]" || raw.isBlank()) return
        val requests = try {
            JSONArray(raw)
        } catch (_: org.json.JSONException) {
            // Preserve a foreign or unreadable cache for recovery.
            store.legacyProblem = true
            return
        }
        val old = mutableListOf<JSONObject>()
        val other = JSONArray()
        for (index in 0 until requests.length()) {
            val request = requests.optJSONObject(index)
            val row = try {
                request?.let { convert(it) }
            } catch (_: org.json.JSONException) {
                null
            } catch (_: java.time.DateTimeException) {
                null
            }
            if (row != null) old.add(row) else other.put(requests.get(index))
        }
        store.legacyProblem = other.length() != 0
        if (old.isEmpty()) return

        if (!store.legacyImported) {
            val active = context.getSystemService(NotificationManager::class.java)
                .activeNotifications.filter { it.tag == null }.associate { it.id to it.postTime }
            for (row in old) {
                // A plugin alarm may have been delivered just as Android
                // replaced the package. Its original notification stays live.
                val shown = active[row.getInt("id")]
                if (shown != null && shown >= row.due - 1000L) continue
                if (row.key !in store.rows) store.rows[row.key] = row
            }
            store.legacyImported = true
            store.save()
        }
        // If interrupted, the durable marker prevents resurrecting stopped or
        // moved entries. Resume arming and withdrawing the same old IDs.
        val clocks = ReminderClocks(context)
        // Exact-alarm access may be granted again before the next unlock.
        // Only retire the old requests after Android accepts the new ones.
        if (!clocks.arm(store.rows.values)) return
        val alarms = context.getSystemService(AlarmManager::class.java)
        val intent = Intent(context, ScheduledNotificationReceiver::class.java)
        val flags = PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        for (row in old.sortedBy { it.due }) {
            val pending = PendingIntent.getBroadcast(context, row.getInt("id"), intent, flags)
            if (pending != null) alarms.cancel(pending)
        }
        // The plugin may have just delivered an older request. Never overwrite
        // its newer snapshot; the next pass will finish retiring the old cache.
        if (prefs.getString(CACHE, null) == raw) {
            check(prefs.edit().putString(CACHE, other.toString()).commit())
        }
    }

    private fun convert(request: JSONObject): JSONObject? {
        val payload = JSONObject(request.getString("payload"))
        val source = payload.getString("source")
        val shift = source == "shift_alarm"
        if (!shift && source != "memory_reminder" && source != "recurrence_reminder") return null
        val local = LocalDateTime.parse(request.getString("scheduledDateTime"))
        val zone = if (shift) ZoneId.systemDefault() else ZoneId.of(request.getString("timeZoneName"))
        val at = local.atZone(zone).toInstant().toEpochMilli()
        val alarm = shift || request.optBoolean("ongoing") || request.optString("category") == "alarm"
        val row = JSONObject()
            .put("source", source).put("id", request.getInt("id"))
            .put("at", at).put("alarm", alarm).put("legacy", true)
            .put("title", request.optString("title").take(160))
            .put("body", request.optString("body").take(512))
            .put("channel", request.getString("channelId"))
            .put("soundName", request.optString("channelName").take(80))
            .put("fingerprint", payload.optInt("fingerprint", -1))
        if (alarm && !request.isNull("sound")) row.put("uri", request.getString("sound"))
        if (shift) {
            row.put("local", local.toString()).put("slot", payload.getInt("alarmIndex"))
                .put("scheduleId", payload.getString("scheduleId"))
        } else {
            row.put("itemId", payload.getString("itemId"))
        }
        return row
    }

    private companion object {
        const val CACHE = "scheduled_notifications"
    }
}
