package com.va97ra.ezhednevnikv2

import android.app.Activity
import android.app.ActivityManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.Settings

internal object ReminderAccess {
    private fun autoStart(context: Context): Intent? {
        val component = ComponentName(
            "com.miui.securitycenter",
            "com.miui.permcenter.autostart.AutoStartManagementActivity"
        )
        return try {
            @Suppress("DEPRECATION")
            val info = context.packageManager.getActivityInfo(component, 0)
            if (info.exported && info.enabled) Intent().setComponent(component) else null
        } catch (_: Exception) {
            null
        }
    }

    fun status(context: Context, store: ReminderStore, clocks: ReminderClocks): Map<String, Any?> {
        check(!store.legacyProblem)
        val notes = context.getSystemService(NotificationManager::class.java)
        val audio = context.getSystemService(AudioManager::class.java)
        val pending = store.rows.values.filterNot { it.has("fired") }.sortedBy { it.due }
        val notifications = ReminderNotification(context)
        val firstByChannel = pending.distinctBy { it.getString("channel") }
        val channels = firstByChannel.map { notifications.channel(it) }
        val unavailable = firstByChannel.getOrNull(channels.indexOfFirst { it.fallback })
        val volume = audio.getStreamVolume(AudioManager.STREAM_ALARM)
        val maxVolume = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM).coerceAtLeast(1)
        return mapOf(
            "notifications" to notes.areNotificationsEnabled(),
            "exact" to clocks.canSchedule,
            "volume" to (volume * 100 / maxVolume),
            "doNotDisturb" to (notes.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL &&
                notes.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_UNKNOWN),
            "batteryRestricted" to (Build.VERSION.SDK_INT >= 28 &&
                context.getSystemService(ActivityManager::class.java).isBackgroundRestricted),
            "autoStart" to (autoStart(context) != null),
            "count" to pending.size,
            "lastMissed" to store.lastMissed.takeIf {
                it > 0 && System.currentTimeMillis() - it in 0L..86_400_000L
            },
            "nextAlarm" to pending.firstOrNull { it.getBoolean("alarm") }?.due,
            "nextReminder" to pending.firstOrNull { !it.getBoolean("alarm") }?.due,
            "channel" to channels.firstOrNull { it.muted }?.id,
            "missingDefault" to channels.any { it.missingDefault },
            "fallback" to (unavailable != null),
            "unavailableTitle" to unavailable?.optString("title"),
            "unavailableAt" to unavailable?.due,
            "unavailableEntry" to unavailable?.optString("itemId"),
            "unavailableShift" to unavailable?.optString("scheduleId")
        )
    }

    fun open(activity: Activity, setting: String?, channel: String?): Boolean {
        val pkg = activity.packageName
        val app = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg"))
        val target = when (setting) {
            "exact" -> if (Build.VERSION.SDK_INT >= 31)
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, app.data) else app
            "notifications" -> if (Build.VERSION.SDK_INT >= 26)
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, pkg) else app
            "channels" -> if (Build.VERSION.SDK_INT >= 26 && channel != null)
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, pkg)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, channel) else app
            "sound" -> Intent(Settings.ACTION_SOUND_SETTINGS)
            "autoStart" -> autoStart(activity) ?: return false
            "battery", "app" -> app
            else -> return false
        }
        return try {
            activity.startActivity(target)
            true
        } catch (_: Exception) {
            false
        }
    }
}
