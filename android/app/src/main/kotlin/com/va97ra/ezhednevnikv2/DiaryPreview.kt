package com.va97ra.ezhednevnikv2

import android.app.Activity
import android.app.ActivityManager
import android.os.Build
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView

/** Quickstep can show a live window before onPause. The saved thumbnail
 * and that live window need separate protection while PIN is enabled. */
internal class DiaryPreview(private val activity: Activity) {
    private var cover: View? = null
    var hidden = true
        set(value) {
            field = value
            if (Build.VERSION.SDK_INT >= 33) activity.setRecentsScreenshotEnabled(!value)
            update()
        }
    var paused = false
        set(value) {
            field = value
            update()
        }
    var onTop = true
        set(value) {
            field = value
            update()
        }

    // Older builds could leave a second empty launcher thumbnail after a
    // notification opened the diary. A new window cannot redact that snapshot.
    @Suppress("DEPRECATION")
    fun discardEmptyPreviews() {
        val current = activity.taskId
        if (current < 0) return
        val manager = activity.getSystemService(ActivityManager::class.java) ?: return
        try {
            for (task in manager.appTasks) {
                val info = task.taskInfo ?: continue
                val id = if (Build.VERSION.SDK_INT >= 29) info.taskId else info.persistentId
                if (id < 0 || id == current || info.baseIntent.component != activity.componentName) continue
                if (info.numActivities != 0 || info.topActivity != null || info.baseActivity != null) continue
                task.finishAndRemoveTask()
            }
        } catch (_: RuntimeException) {
            // The system may remove the same task while enumerating recents.
            // The current window must remain protected even in that case.
        }
    }

    private fun update() {
        val conceal = hidden && (paused || !onTop)
        if (conceal) {
            if (cover == null) cover = createCover()
            cover?.visibility = View.VISIBLE
            if (Build.VERSION.SDK_INT < 33) {
                activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
        } else {
            cover?.visibility = View.GONE
            if (Build.VERSION.SDK_INT < 33) {
                activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
        }
    }

    private fun createCover(): View {
        val side = (activity.resources.displayMetrics.density * 72).toInt()
        val icon = ImageView(activity).apply {
            setImageResource(R.mipmap.ic_launcher)
            contentDescription = activity.getString(R.string.app_name)
        }
        val panel = FrameLayout(activity).apply {
            setBackgroundColor(activity.getColor(R.color.app_background))
            addView(icon, FrameLayout.LayoutParams(side, side, Gravity.CENTER))
        }
        activity.addContentView(panel, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        return panel
    }
}
