package com.va97ra.ezhednevnikv2

import android.app.NotificationManager
import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileNotFoundException
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** A rebuildable delivery queue. It never opens or writes the diary.
 * All callers run on ReminderReceiver's single background executor. */
internal class ReminderStore(context: Context) {
    private val file = AtomicFile(File(context.noBackupFilesDir, "diary-reminders-v1"))
    val rows = linkedMapOf<String, JSONObject>()
    var lastMissed = 0L
    var legacyImported = false
    var legacyProblem = false

    init {
        val bytes = try {
            file.readFully()
        } catch (error: FileNotFoundException) {
            if (file.baseFile.exists()) throw error
            null
        }
        if (bytes != null) {
            val cipher = Cipher.getInstance(TRANSFORM)
            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, bytes, 0, IV_SIZE))
            val data = cipher.doFinal(bytes, IV_SIZE, bytes.size - IV_SIZE)
            val text = String(data, Charsets.UTF_8)
            val array = if (text.startsWith("[")) JSONArray(text) else {
                val saved = JSONObject(text)
                lastMissed = saved.optLong("lastMissed")
                legacyImported = saved.optBoolean("legacyImported")
                saved.getJSONArray("rows")
            }
            for (i in 0 until array.length()) {
                val row = array.getJSONObject(i)
                rows[row.key] = row
            }
        }
        LegacyReminders(context).transfer(this)
    }

    // A timed-out notification, a reboot or a system dismissal need not send
    // the delete intent. Never retain their inactive one-use tickets forever.
    fun retireDismissed(context: Context) {
        val now = System.currentTimeMillis()
        val fired = rows.values.filter { it.has("fired") && now - it.getLong("fired") >= 30_000L }
        if (fired.isEmpty()) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val active = try {
            manager.activeNotifications.mapNotNull { it.tag }.toSet()
        } catch (_: RuntimeException) {
            null
        }
        var changed = false
        for (row in fired) {
            val expired = row.getBoolean("alarm") &&
                now - row.getLong("fired") >= ReminderClocks.ALARM_DURATION
            if (expired) ReminderNotification(context).cancel(row.key)
            if (expired || (active != null && row.key !in active)) {
                rows.remove(row.key)
                changed = true
            }
        }
        if (changed) save()
    }

    fun save() {
        val cipher = Cipher.getInstance(TRANSFORM)
        cipher.init(Cipher.ENCRYPT_MODE, key())
        check(cipher.iv.size == IV_SIZE)
        val saved = JSONObject().put("rows", JSONArray(rows.values)).put("lastMissed", lastMissed)
            .put("legacyImported", legacyImported)
        val data = cipher.doFinal(saved.toString().toByteArray(Charsets.UTF_8))
        val bytes = cipher.iv + data
        val stream = file.startWrite()
        try {
            stream.write(bytes)
            file.finishWrite(stream)
        } catch (error: Exception) {
            file.failWrite(stream)
            throw error
        }
        // AtomicFile can log a failed rename without throwing. A migration
        // must not retire the previous scheduler without a durable new copy.
        check(file.readFully().contentEquals(bytes))
    }

    fun markMissed(row: JSONObject) {
        lastMissed = maxOf(lastMissed, row.due)
        rows.remove(row.key)
    }

    fun pending(source: String) = rows.values.filter { it.getString("source") == source }
        .map { row ->
            mapOf(
                "id" to row.getInt("id"),
                "fingerprint" to row.getInt("fingerprint"),
                "legacyAt" to if (row.optBoolean("legacy")) row.getLong("at") else null,
                // A due broadcast may already be waiting for the worker.
                "triggered" to (row.has("fired") || row.has("snooze") ||
                    row.due <= System.currentTimeMillis())
            )
        }

    fun change(source: String, remove: List<Int>, put: List<Map<String, Any>>): Set<String> {
        val replaced = mutableSetOf<String>()
        for (id in remove) {
            val key = "$source:$id"
            if (rows.remove(key) != null) replaced.add(key)
        }
        for (values in put) {
            val row = JSONObject(values).put("source", source)
            val previous = rows[row.key]
            if (previous != null && previous.getInt("fingerprint") == row.getInt("fingerprint")) {
                continue
            }
            if (previous != null) replaced.add(row.key)
            rows[row.key] = row
        }
        if (replaced.isNotEmpty() || put.isNotEmpty()) save()
        return replaced
    }

    private fun key(): SecretKey {
        val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
        (store.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, PROVIDER)
        generator.init(
            KeyGenParameterSpec.Builder(
                ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build()
        )
        return generator.generateKey()
    }

    private companion object {
        const val PROVIDER = "AndroidKeyStore"
        const val TRANSFORM = "AES/GCM/NoPadding"
        const val ALIAS = "diary-notifications-v1"
        const val IV_SIZE = 12
    }
}

internal val JSONObject.key: String get() = getString("source") + ":" + getInt("id")
internal val JSONObject.due: Long get() = optLong("snooze", getLong("at"))
internal val JSONObject.attempt: Long get() = optLong("retryAt", due)
