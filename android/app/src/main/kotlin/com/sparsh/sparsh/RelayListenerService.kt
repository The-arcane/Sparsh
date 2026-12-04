package com.sparsh.sparsh

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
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
import kotlin.math.exp

class RelayListenerService : NotificationListenerService() {

    companion object {
        @Volatile
        var isConnected: Boolean = false
            private set

        const val PATTERNS_FILE = "relay_patterns.json"
        const val CONFIG_FILE = "relay_config.json"
        const val MODEL_FILE = "relay_nb_model.json"
        const val EVENTS_FILE = "relay_events.jsonl"

        private val recentDedupe = ConcurrentHashMap<String, Long>()
    }

    private lateinit var hapticEngine: HapticEngine
    private val mainHandler = Handler(Looper.getMainLooper())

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

        val flags = notification.flags
        if ((flags and Notification.FLAG_ONGOING_EVENT) != 0) return
        if ((flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

        val pkg = sbn.packageName ?: return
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

        val eventType = classifyEventType(pkg, notification.category)

        // Respect per-category toggles
        val allowCalls = config.optBoolean("allowCalls", true)
        val allowMessages = config.optBoolean("allowMessages", true)
        val allowCalendar = config.optBoolean("allowCalendar", true)
        val allowAlerts = config.optBoolean("allowAlerts", false)
        if (!isOwnTest) {
            when (eventType) {
                "call" -> if (!allowCalls) return
                "message" -> if (!allowMessages) return
                "calendar" -> if (!allowCalendar) return
                else -> if (!allowAlerts) return
            }
        }

        val cooldownMs = config.optLong("cooldownMs", 4000L).coerceIn(1000L, 30000L)
        val dedupeKey = "$pkg:${notification.category ?: "none"}"
        val now = System.currentTimeMillis()
        val lastFired = recentDedupe[dedupeKey] ?: 0L
        if (!isOwnTest && (now - lastFired) < cooldownMs) return
        recentDedupe[dedupeKey] = now

        // Read title & text strictly in RAM for matching/classification — NEVER persisted!
        val titleInMemory = notification.extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val textInMemory = notification.extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""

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

        val aiEnabled = config.optBoolean("aiUrgencyEnabled", true)
        val muteLowPromo = config.optBoolean("muteLowPromo", true)
        val aiUrgency = if (aiEnabled) classifyUrgencyOffline("$titleInMemory $textInMemory") else null

        val urgency = when {
            eventType == "call" || notification.category == Notification.CATEGORY_ALARM -> "high"
            isFavourite -> "high"
            aiUrgency != null -> aiUrgency
            eventType == "message" || eventType == "calendar" -> "normal"
            else -> "low"
        }

        // Skip promotional/low-priority noise when user enables Mute Promos
        if (!isOwnTest && muteLowPromo && !isFavourite && urgency == "low" && eventType != "call") {
            return
        }

        val patternKey = "${eventType}_${senderTier}_${urgency}"
        val rawPatternMap = loadCompiledPattern(patternKey) ?: return

        // Use USAGE_ALARM for VIP / high-urgency cues so Android 15 / OxygenOS plays immediately
        // while screen is locked (instead of deferring until screen-on), and briefly hold a 4s
        // partial wake lock with a 450ms offset so the source app's default buzz doesn't cancel ours.
        val patternMap = rawPatternMap.toMutableMap()
        if (isFavourite || urgency == "high") {
            patternMap["usage"] = "alarm"
        }

        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        val wakeLock = try {
            pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sparsh:relay_haptic")?.apply {
                setReferenceCounted(false)
                acquire(4000L)
            }
        } catch (_: Throwable) {
            null
        }

        mainHandler.postDelayed({
            try {
                hapticEngine.playPattern(patternMap)
            } finally {
                try {
                    if (wakeLock?.isHeld == true) wakeLock.release()
                } catch (_: Throwable) {}
            }
        }, if (isOwnTest) 100L else 450L)

        appendMetadataEvent(
            sourceLabel = friendlyAppLabel(pkg, isOwnTest),
            eventType = eventType,
            senderTier = senderTier,
            urgency = urgency
        )
    }

    /**
     * Runs the exported on-device Multinomial Naive Bayes weights strictly in RAM.
     * Returns "high", "normal", "low", or null if model file is missing or confidence < 0.55.
     */
    private fun classifyUrgencyOffline(rawText: String): String? {
        val modelFile = File(filesDir, MODEL_FILE)
        if (!modelFile.exists()) return null
        val tokens = rawText.lowercase(Locale.US)
            .replace(Regex("[^a-z0-9\\s]"), " ")
            .split(Regex("\\s+"))
            .filter { it.length >= 2 }
        if (tokens.isEmpty()) return null

        return try {
            val root = JSONObject(modelFile.readText())
            val priors = root.getJSONObject("logPrior")
            val unseen = root.getJSONObject("unseenLogLikelihood")
            val likes = root.getJSONObject("logLikelihood")
            val classes = listOf("high", "normal", "low")
            val scores = mutableMapOf<String, Double>()

            for (c in classes) {
                var s = priors.getDouble(c)
                val unseenVal = unseen.getDouble(c)
                val classLikes = likes.getJSONObject(c)
                for (tok in tokens) {
                    s += if (classLikes.has(tok)) classLikes.getDouble(tok) else unseenVal
                }
                scores[c] = s
            }
            val maxScore = scores.values.maxOrNull() ?: return null
            val expMap = scores.mapValues { exp(it.value - maxScore) }
            val sumExp = expMap.values.sum()
            val best = expMap.maxByOrNull { it.value } ?: return null
            val conf = best.value / sumExp
            if (conf >= 0.55) best.key else null
        } catch (_: Throwable) {
            null
        }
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
