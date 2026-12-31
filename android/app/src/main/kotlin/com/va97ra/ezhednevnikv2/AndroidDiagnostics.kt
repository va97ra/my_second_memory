package com.va97ra.ezhednevnikv2

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

/** Only the running build and crash codes for this installation.
 * Never pass the process description, logs, trace streams or user data.
 */
internal fun registerAndroidDiagnostics(context: Context, messenger: BinaryMessenger) {
    MethodChannel(
        messenger,
        "ezhednevnik_v2/diagnostics",
        StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue()
    ).setMethodCallHandler { call, result ->
        if (call.method != "recentFailures") {
            result.notImplemented()
            return@setMethodCallHandler
        }
        try {
            @Suppress("DEPRECATION")
            val pkg = context.packageManager.getPackageInfo(context.packageName, 0)
            @Suppress("DEPRECATION")
            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                pkg.longVersionCode
            } else {
                pkg.versionCode.toLong()
            }
            val exits = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                processFailures(context, pkg.lastUpdateTime)
            } else {
                emptyList()
            }
            result.success(
                mapOf(
                    "version" to "${pkg.versionName}+$code",
                    "api" to Build.VERSION.SDK_INT,
                    "exits" to exits
                )
            )
        } catch (_: Exception) {
            result.error("diagnostics_unavailable", null, null)
        }
    }
}

@RequiresApi(Build.VERSION_CODES.R)
private fun processFailures(context: Context, since: Long): List<Map<String, Any>> {
    val manager = context.getSystemService(ActivityManager::class.java) ?: return emptyList()
    return manager.getHistoricalProcessExitReasons(context.packageName, 0, 16)
        .asReversed()
        .mapNotNull { exit ->
            if (exit.timestamp < since || exit.processName != context.packageName) {
                return@mapNotNull null
            }
            val reason = when (exit.reason) {
                ApplicationExitInfo.REASON_CRASH -> "crash"
                ApplicationExitInfo.REASON_CRASH_NATIVE -> "nativeCrash"
                ApplicationExitInfo.REASON_ANR -> "notResponding"
                ApplicationExitInfo.REASON_INITIALIZATION_FAILURE -> "initialization"
                else -> return@mapNotNull null
            }
            mapOf("at" to exit.timestamp, "reason" to reason)
        }
}
