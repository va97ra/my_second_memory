package com.va97ra.ezhednevnikv2

import android.app.Activity
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.view.HapticFeedbackConstants
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.IOException

/**
 * Отклик кнопок: толчок и короткий звук.
 *
 * Толчок просят у системы готовым жестом, а не миллисекундами: у каждого
 * телефона свой мотор, и производитель уже подобрал под него силу. Системный
 * выключатель вибрации при этом тоже уважается.
 *
 * Звук просят не в главном потоке: там рисуется кадр, и нажатие ждало бы его.
 */
class PressFeel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(
        messenger,
        "ezhednevnik_v2/feel",
        StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue(),
    )

    // Звук отклика, а не музыка: молчит в беззвучном режиме и не мешает плееру.
    private val pool = SoundPool.Builder()
        .setMaxStreams(6)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        .build()

    private val sounds = mutableMapOf<String, Int>()
    private val ready = mutableSetOf<Int>()

    /** Попросили сыграть с такой громкостью раньше, чем звук прочитан. */
    private val awaited = mutableMapOf<Int, Float>()

    init {
        pool.setOnLoadCompleteListener { _, sound, status -> loaded(sound, status == 0) }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> {
                    (call.arguments as? List<*>)?.forEach { load(it as String) }
                    result.success(null)
                }
                "play" -> {
                    val volume = call.argument<Double>("volume")!!.toFloat()
                    load(call.argument<String>("asset")!!)?.let { play(it, volume) }
                    result.success(null)
                }
                "haptic" -> {
                    val gesture = gesture(call.arguments as String)
                    val view = activity.window.decorView
                    view.post { view.performHapticFeedback(gesture) }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        pool.release()
    }

    /**
     * Скорость всегда обычная: файлы записаны с частотой самого телефона, и
     * только такой звук Android пускает по быстрой дорожке.
     */
    @Synchronized
    private fun play(sound: Int, volume: Float) {
        if (sound in ready) {
            pool.play(sound, volume, volume, 1, 0, 1f)
        } else {
            awaited[sound] = volume
        }
    }

    @Synchronized
    private fun loaded(sound: Int, whole: Boolean) {
        val volume = awaited.remove(sound)
        if (!whole) return
        ready += sound
        if (volume != null) play(sound, volume)
    }

    @Synchronized
    private fun load(asset: String): Int? = sounds[asset] ?: try {
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
        activity.assets.openFd(key).use { pool.load(it, 1) }
            .also { sounds[asset] = it }
    } catch (_: IOException) {
        null
    }

    private fun gesture(kind: String): Int = when (kind) {
        "keyUp" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            HapticFeedbackConstants.KEYBOARD_RELEASE
        } else {
            HapticFeedbackConstants.CLOCK_TICK
        }
        "toggle" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            HapticFeedbackConstants.TOGGLE_ON
        } else {
            HapticFeedbackConstants.CONTEXT_CLICK
        }
        "done" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            HapticFeedbackConstants.CONFIRM
        } else {
            HapticFeedbackConstants.VIRTUAL_KEY
        }
        // Печать бьёт сильнее всего остального.
        "seal" -> HapticFeedbackConstants.LONG_PRESS
        "soft" -> HapticFeedbackConstants.CONTEXT_CLICK
        "page", "tick" -> HapticFeedbackConstants.CLOCK_TICK
        else -> HapticFeedbackConstants.KEYBOARD_TAP
    }
}
