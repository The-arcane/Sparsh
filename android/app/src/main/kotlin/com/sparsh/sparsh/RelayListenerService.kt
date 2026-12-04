package com.sparsh.sparsh

import android.app.Notification
import android.content.ComponentName
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.ConcurrentHashMap

class RelayListenerService : NotificationListenerService() {

    companion object {
        @Volatile
        var isConnected: Boolean = false
            private set

        const val PATTERNS_FILE = "relay_patterns.json"
        const val CONFIG_FILE = "relay_config.json"
        const val EVENTS_FILE = "relay_events.jsonl"

        private val recentDedupe = ConcurrentHashMap<String, Long>()
    }

    private lateinit var hapticEngine: HapticEngine

    override fun onCreate() {
        super.onCreate()
        hapticEngine = HapticEngine(applicationContext)
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        isConnected = true
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        isConnected = false
        try {
            requestRebind(ComponentName(this, RelayListenerService::class.java))
        } catch (_: Throwable) {
            // Best-effort rebind
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val notification = sbn.notification ?: return

        // Skip ongoing or group summary notifications to avoid spam/duplicates
        val flags = notification.flags
        if ((flags and Notification.FLAG_ONGOING_EVENT) != 0) return
        if ((flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

        val pkg = sbn.packageName ?: return
        // Ignore our own non-test notifications
        val isOwnTest = pkg == packageName && sbn.tag == "sparsh_relay_test"
        if (pkg == packageName && !isOwnTest) return

        val configFile = File(filesDir, CONFIG_FILE)
        if (!configFile.exists()) return
        val config = try {
            JSONObject(configFile.readText())
        } catch (_: Throwable) {
            return
        }
        if (!config.optBoolean("enabled", false)) return

        val cooldownMs = config.optLong("cooldownMs", 4000L).coerceIn(1000L, 30000L)
        val dedupeKey = "$pkg:${notification.category ?: "none"}"
        val now = System.currentTimeMillis()
        val lastFired = recentDedupe[dedupeKey] ?: 0L
        if (!isOwnTest && (now - lastFired) < cooldownMs) return
        recentDedupe[dedupeKey] = now

        val eventType = classifyEventType(pkg, notification.category)
        val titleInMemory = notification.extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val favourites = mutableListOf<String>()
        val favArr = config.optJSONArray("favourites")
        if (favArr != null) {
            for (i in 0 until favArr.length()) {
                val f = favArr.optString(i).trim()
                if (f.isNotEmpty()) favourites.add(f)
            }
        }

        val isFavourite = titleInMemory.isNotEmpty() &&
            favourites.any { fav -> titleInMemory.contains(fav, ignoreCase = true) }

        val senderTier = when {
            isFavourite -> "favourite"
            isKnownCommsApp(pkg) -> "known"
            else -> "other"
        }

        val urgency = when {
            eventType == "call" || notification.category == Notification.CATEGORY_ALARM -> "high"
            isFavourite -> "high"
            eventType == "message" || eventType == "calendar" -> "normal"
            else -> "low"
        }

        val patternKey = "${eventType}_${senderTier}_${urgency}"
        val patternMap = loadCompiledPattern(patternKey) ?: return

        hapticEngine.playPattern(patternMap)

        // Persist metadata ONLY — NEVER store notification title or message text
        appendMetadataEvent(
            sourceLabel = friendlyAppLabel(pkg, isOwnTest),
            eventType = eventType,
            senderTier = senderTier,
            urgency = urgency
        )
    }

    private fun classifyEventType(pkg: String, category: String?): String {
        return when (category) {
            Notification.CATEGORY_CALL, Notification.CATEGORY_MISSED_CALL -> "call"
            Notification.CATEGORY_MESSAGE, Notification.CATEGORY_EMAIL, Notification.CATEGORY_SOCIAL -> "message"
            Notification.CATEGORY_EVENT, Notification.CATEGORY_REMINDER, Notification.CATEGORY_ALARM -> "calendar"
            else -> when {
                isKnownCommsApp(pkg) -> "message"
                pkg.contains("calendar", ignoreCase = true) || pkg.contains("clock", ignoreCase = true) -> "calendar"
                pkg.contains("dialer", ignoreCase = true) || pkg.contains("telecom", ignoreCase = true) -> "call"
                else -> "alert"
            }
        }
    }

    private fun isKnownCommsApp(pkg: String): Boolean {
        return pkg == "com.whatsapp" ||
            pkg == "com.whatsapp.w4b" ||
            pkg == "org.telegram.messenger" ||
            pkg == "com.google.android.apps.messaging" ||
            pkg == "com.android.mms" ||
            pkg == "com.instagram.android" ||
            pkg == "com.google.android.gm" ||
            pkg == "com.slack" ||
            pkg == "com.microsoft.teams" ||
            pkg == packageName
    }

    private fun friendlyAppLabel(pkg: String, isOwnTest: Boolean): String {
        if (isOwnTest) return "Sparsh Test"
        return try {
            val ai = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(ai).toString()
        } catch (_: Throwable) {
            pkg.substringAfterLast('.')
        }
    }

    private fun loadCompiledPattern(key: String): Map<String, Any>? {
        val file = File(filesDir, PATTERNS_FILE)
        if (!file.exists()) return null
        return try {
            val root = JSONObject(file.readText())
            val obj = root.optJSONObject(key) ?: return null
            jsonObjectToMap(obj)
        } catch (_: Throwable) {
            null
        }
    }

    private fun jsonObjectToMap(obj: JSONObject): Map<String, Any> {
        val map = mutableMapOf<String, Any>()
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val v = obj.get(k)
            map[k] = when (v) {
                is JSONObject -> jsonObjectToMap(v)
                is JSONArray -> jsonArrayToList(v)
                else -> v
            }
        }
        return map
    }

    private fun jsonArrayToList(arr: JSONArray): List<Any> {
        val list = mutableListOf<Any>()
        for (i in 0 until arr.length()) {
            val v = arr.get(i)
            list.add(
                when (v) {
                    is JSONObject -> jsonObjectToMap(v)
                    is JSONArray -> jsonArrayToList(v)
                    else -> v
                }
            )
        }
        return list
    }

    private fun appendMetadataEvent(
        sourceLabel: String,
        eventType: String,
        senderTier: String,
        urgency: String
    ) {
        try {
            val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
            sdf.timeZone = TimeZone.getTimeZone("UTC")
            val event = JSONObject()
                .put("timestampIso", sdf.format(Date()))
                .put("sourceLabel", sourceLabel)
                .put("eventType", eventType)
                .put("senderTier", senderTier)
                .put("urgency", urgency)

            val file = File(filesDir, EVENTS_FILE)
            val lines = if (file.exists()) file.readLines().toMutableList() else mutableListOf()
            lines.add(event.toString())
            val trimmed = if (lines.size > 50) lines.takeLast(50) else lines
            file.writeText(trimmed.joinToString("\n"))
        } catch (_: Throwable) {
            // Non-fatal
        }
    }
}
