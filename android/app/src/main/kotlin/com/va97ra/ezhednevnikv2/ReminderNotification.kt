package com.va97ra.ezhednevnikv2

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import org.json.JSONObject

internal class ReminderNotification(private val context: Context) {
    private val manager = context.getSystemService(NotificationManager::class.java)
    private val sounds = mutableMapOf<String, Uri?>()

    data class Channel(val id: String, val sound: Uri?, val fallback: Boolean, val muted: Boolean,
                       val missingDefault: Boolean = false)

    /** Never try an arbitrary provider from an imported or synced URI. */
    private fun localSound(value: String): Uri? {
        if (sounds.containsKey(value)) return sounds[value]
        val uri = Uri.parse(value)
        val resolver = context.contentResolver
        val local = try {
            val known = uri.scheme == "content" && (
                (uri.authority == "media" && "audio" in uri.pathSegments) ||
                    resolver.persistedUriPermissions.any { it.uri == uri && it.isReadPermission }
                )
            if (known && resolver.openAssetFileDescriptor(uri, "r")?.use { true } == true) uri
            else null
        } catch (_: Exception) {
            null
        }
        sounds[value] = local
        return local
    }

    fun channel(row: JSONObject, create: Boolean = false): Channel {
        val alarm = row.getBoolean("alarm")
        val chosen = row.optString("uri")
        val system = Settings.System.DEFAULT_ALARM_ALERT_URI
        val custom = alarm && chosen.isNotBlank() && chosen != system.toString()
        val sound = when {
            !alarm -> Settings.System.DEFAULT_NOTIFICATION_URI
            custom -> localSound(chosen)
            else -> system
        }
        val fallback = sound == null
        val original = row.getString("channel")
        val uri = sound ?: system
        val id = if (fallback) "diary_alarm_system_v1" else original
        fun missingDefault(value: Uri?) = alarm && value == system &&
            RingtoneManager.getActualDefaultRingtoneUri(context, RingtoneManager.TYPE_ALARM) == null
        if (Build.VERSION.SDK_INT < 26) return Channel(id, uri, fallback, false, missingDefault(uri))

        val old = manager.getNotificationChannel(original)
        // A disabled channel is a user choice. Missing media must not bypass it.
        if (old != null && muted(old, alarm)) {
            return Channel(original, old.sound, fallback, true)
        }
        val existing = manager.getNotificationChannel(id)
        if (!create && existing == null) return Channel(id, uri, fallback, false, missingDefault(uri))
        if (existing == null) {
            val label = when {
                !alarm -> context.getString(R.string.diary_reminders)
                fallback -> context.getString(R.string.diary_alarm_fallback)
                else -> row.optString("soundName").ifBlank { context.getString(R.string.diary_shift_alarms) }
            }
            val channel = NotificationChannel(id, label, NotificationManager.IMPORTANCE_HIGH)
            channel.enableVibration(true)
            val usage = if (alarm) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION
            channel.setSound(uri, AudioAttributes.Builder().setUsage(usage)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
            manager.createNotificationChannel(channel)
        }
        val actual = manager.getNotificationChannel(id)
        return Channel(id, uri, fallback, actual == null || muted(actual, alarm),
            missingDefault(actual?.sound))
    }

    @androidx.annotation.RequiresApi(26)
    private fun muted(channel: NotificationChannel, alarm: Boolean): Boolean =
        channel.importance == NotificationManager.IMPORTANCE_NONE ||
            (alarm && (channel.sound == null ||
                channel.importance < NotificationManager.IMPORTANCE_DEFAULT))

    fun cancel(key: String) = manager.cancel(key, NOTE)

    fun show(row: JSONObject, canSnooze: Boolean): Boolean {
        if (!manager.areNotificationsEnabled()) return false
        val alarm = row.getBoolean("alarm")
        val channel = channel(row, create = true)
        if (Build.VERSION.SDK_INT >= 26 &&
            manager.getNotificationChannel(channel.id)?.importance == NotificationManager.IMPORTANCE_NONE
        ) return false
        val body = when (row.optInt("slot", -1)) {
            0 -> context.getString(R.string.diary_today_shift)
            1 -> context.getString(R.string.diary_next_shift)
            else -> row.optString("body").ifBlank { context.getString(R.string.diary_planned_entry) }
        }
        val open = action(row, OPEN)
        val stop = action(row, STOP)
        val builder = NotificationCompat.Builder(context, channel.id)
            .setSmallIcon(R.drawable.ic_diary_alarm)
            .setContentTitle(row.optString("title").ifBlank { context.getString(R.string.app_name) })
            .setContentText(body)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setCategory(if (alarm) NotificationCompat.CATEGORY_ALARM else NotificationCompat.CATEGORY_REMINDER)
            .setPriority(if (alarm) NotificationCompat.PRIORITY_MAX else NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(open)
            .setDeleteIntent(stop)
            .setAutoCancel(false)
            .setOngoing(alarm)
            .setWhen(row.due)
            .setOnlyAlertOnce(true)
        if (Build.VERSION.SDK_INT < 26) {
            builder.setSound(channel.sound, if (alarm) android.media.AudioManager.STREAM_ALARM
                else android.media.AudioManager.STREAM_NOTIFICATION)
            builder.setVibrate(longArrayOf(0, 350, 250, 350))
        }
        if (alarm) {
            builder.setTimeoutAfter(ReminderClocks.ALARM_DURATION)
            builder.addAction(0, context.getString(R.string.diary_alarm_stop), stop)
            if (canSnooze) builder.addAction(0, context.getString(R.string.diary_alarm_snooze), action(row, SNOOZE))
        }
        if (row.has("itemId")) builder.addAction(0, context.getString(R.string.diary_alarm_open), open)
        val note = builder.build()
        if (alarm) note.flags = note.flags or Notification.FLAG_INSISTENT
        manager.notify(row.key, NOTE, note)
        return true
    }

    private fun action(row: JSONObject, action: String): PendingIntent {
        val open = action == OPEN
        val target = if (open) MainActivity::class.java else ReminderReceiver::class.java
        val intent = Intent(context, target).setAction(action)
        intent.data = Uri.Builder().scheme("diary-reminder").authority("local")
            .appendPath(row.key).appendPath(row.getString("ticket")).build()
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return if (open) {
            intent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            PendingIntent.getActivity(context, 0, intent, flags)
        } else {
            PendingIntent.getBroadcast(context, 0, intent, flags)
        }
    }

    companion object {
        const val STOP = "com.va97ra.ezhednevnikv2.STOP_ALARM"
        const val SNOOZE = "com.va97ra.ezhednevnikv2.SNOOZE"
        const val OPEN = "com.va97ra.ezhednevnikv2.OPEN_RECORD"
        const val NOTE = 1
    }
}
