package com.sparsh.sparsh

import android.app.Notification
import android.app.RemoteInput
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import kotlin.math.exp

class RelayListenerService : NotificationListenerService() {

    companion object {
        @Volatile
        var isConnected: Boolean = false
            private set

        @Volatile
        var activeInstance: RelayListenerService? = null
            private set

        const val PATTERNS_FILE = "relay_patterns.json"
        const val CONFIG_FILE = "relay_config.json"
        const val MODEL_FILE = "relay_nb_model.json"
        const val EVENTS_FILE = "relay_events.jsonl"

        data class LiveReplyContext(
            val sender: String,
            val groupName: String,
            val messagePreview: String
        )

        private val recentDedupe = ConcurrentHashMap<String, Long>()
        private val replyActions = LinkedHashMap<String, Notification.Action>()
        private val replyContexts = LinkedHashMap<String, LiveReplyContext>()
        private val zwFeelingRegex = Regex("\u2060([\u200B\u200C\u200D\uFEFF]{8,})\u2060")
        private val zwDigits = listOf('\u200B', '\u200C', '\u200D', '\uFEFF')

        fun getReplyContext(alertId: String): Map<String, String>? {
            val ctx = synchronized(replyContexts) { replyContexts[alertId] } ?: return null
            return mapOf(
                "sender" to ctx.sender,
                "groupName" to ctx.groupName,
                "messagePreview" to ctx.messagePreview
            )
        }

        fun replyToAlert(context: Context, alertId: String, replyText: String): Boolean {
            val action = synchronized(replyActions) { replyActions[alertId] } ?: return false
            val remoteInputs = action.remoteInputs ?: return false
            if (remoteInputs.isEmpty()) return false
            return try {
                val intent = Intent()
                val bundle = Bundle()
                for (ri in remoteInputs) {
                    bundle.putCharSequence(ri.resultKey, replyText)
                }
                RemoteInput.addResultsToIntent(remoteInputs, intent, bundle)
                action.actionIntent.send(context, 0, intent)
                true
            } catch (_: Throwable) {
                false
            }
        }
    }

    private lateinit var hapticEngine: HapticEngine
    private val playExecutor = Executors.newSingleThreadExecutor()

    override fun onCreate() {
        super.onCreate()
        hapticEngine = HapticEngine(applicationContext)
        activeInstance = this
    }

    override fun onDestroy() {
        if (activeInstance == this) activeInstance = null
        try {
            playExecutor.shutdownNow()
        } catch (_: Throwable) {}
        super.onDestroy()
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        isConnected = true
        activeInstance = this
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

        val rawPkg = sbn.packageName ?: return
        val isOwnTest = rawPkg == packageName && sbn.tag == "sparsh_relay_test"
        if (rawPkg == packageName && !isOwnTest) return

        val configFile = File(filesDir, CONFIG_FILE)
        if (!configFile.exists()) return
        val config = try {
            JSONObject(configFile.readText())
        } catch (_: Throwable) {
            return
        }
        if (!config.optBoolean("enabled", false)) return

        // For Sparsh's own multi-app demo test notifications, allow overriding simulated package
        val testPkgOverride = if (isOwnTest) notification.extras?.getString("sparsh_test_pkg") else null
        val pkg = testPkgOverride ?: rawPkg

        // Read title & text strictly in RAM — NEVER persisted to disk!
        val titleInMemory = notification.extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val textInMemory = notification.extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        val combinedInMemory = "$titleInMemory $textInMemory"

        // 1. Check for Live Google Maps Turn-by-Turn Navigation (Rider / Commuter Mode!)
        if (pkg == "com.google.android.apps.maps") {
            val mapsCue = parseGoogleMapsDirection(combinedInMemory)
            if (mapsCue != null) {
                val (dirName, segs) = mapsCue
                val patternMap = mapOf(
                    "tier" to "rich",
                    "usage" to "alarm",
                    "segments" to segs
                )
                playWithWakeLock(patternMap, delayMs = 80L)
                appendMetadataEvent(
                    alertId = UUID.randomUUID().toString().take(8),
                    pkg = pkg,
                    sourceLabel = "Google Maps",
                    eventType = "alert",
                    senderTier = "known",
                    urgency = "high",
                    touch = "arrow",
                    reason = "$dirName · Rider Mode",
                    replyCategory = "general",
                    canReply = false,
                    silenced = false
                )
                return
            }
        }

        // 2. Check for "Send a Feeling" token (invisible zero-width) — plays immediately even with screen off!
        val feelingSegments = decodeFeelingFromText(combinedInMemory)
        if (feelingSegments != null) {
            val alertId = UUID.randomUUID().toString().take(8)
            val replyAction = findReplyAction(notification)
            if (replyAction != null) cacheReplyAction(alertId, replyAction)

            val patternMap = mapOf(
                "tier" to "rich",
                "usage" to "alarm",
                "segments" to feelingSegments
            )
            playWithWakeLock(patternMap, delayMs = if (isOwnTest) 100L else 350L)
            appendMetadataEvent(
                alertId = alertId,
                pkg = pkg,
                sourceLabel = friendlyAppLabel(pkg, isOwnTest, testPkgOverride),
                eventType = "feeling",
                senderTier = "favourite",
                urgency = "high",
                touch = "hug",
                reason = "Shared feeling touch",
                replyCategory = "thanks",
                canReply = replyAction != null,
                silenced = false
            )
            return
        }

        val eventType = classifyEventType(pkg, notification.category)

        // Dedupe rapid repeats from the same app
        val cooldownMs = config.optLong("cooldownMs", 3500L).coerceIn(1000L, 30000L)
        val dedupeKey = "$pkg:${notification.category ?: "none"}"
        val now = System.currentTimeMillis()
        val lastFired = recentDedupe[dedupeKey] ?: 0L
        if (!isOwnTest && (now - lastFired) < cooldownMs) return
        recentDedupe[dedupeKey] = now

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

        // Per-app rule lookup (fixes "all apps feel the same"!)
        val appRulesObj = config.optJSONObject("appRules")
        val ruleObj = appRulesObj?.optJSONObject(pkg)
        val ruleTouch = ruleObj?.optString("touch")?.takeIf { it.isNotEmpty() } ?: defaultTouchFor(pkg, eventType)
        val ruleLevel = ruleObj?.optString("level")?.takeIf { it.isNotEmpty() } ?: "auto"

        val isMoneySms = isMoneyOrOtp(combinedInMemory)
        val effectiveTouch = when {
            isFavourite -> "hug"
            isMoneySms -> "chaChing"
            else -> ruleTouch
        }

        val aiEnabled = config.optBoolean("aiUrgencyEnabled", true)
        val muteLowPromo = config.optBoolean("muteLowPromo", true)
        val aiUrgency = if (aiEnabled) classifyUrgencyOffline(combinedInMemory) else null

        val urgency = when {
            ruleLevel == "mute" && !isFavourite -> "low"
            ruleLevel == "important" -> "high"
            ruleLevel == "normal" -> "normal"
            eventType == "call" || notification.category == Notification.CATEGORY_ALARM -> "high"
            isFavourite -> "high"
            isMoneySms -> "high"
            aiUrgency != null -> aiUrgency
            eventType == "message" || eventType == "calendar" -> "normal"
            else -> "low"
        }

        val riderMode = config.optBoolean("riderModeEnabled", false)
        val quietSilenced = !isOwnTest && (isInQuietHours(config) || riderMode) && urgency != "high" && !isFavourite
        val promoSilenced = !isOwnTest && (ruleLevel == "mute" || (muteLowPromo && urgency == "low" && eventType != "call")) && !isFavourite
        val silenced = quietSilenced || promoSilenced

        val reason = buildReasonBucket(
            isFavourite = isFavourite,
            isMoneySms = isMoneySms,
            eventType = eventType,
            ruleLevel = ruleLevel,
            quietSilenced = quietSilenced,
            promoSilenced = promoSilenced,
            urgency = urgency
        )

        val rawReplyAction = findReplyAction(notification)
        val isPromoOrCompany = isAutomatedOrPromoMessage(pkg, titleInMemory, textInMemory, silenced)
        val allowReply = rawReplyAction != null && !isPromoOrCompany
        val alertId = UUID.randomUUID().toString().take(8)
        if (allowReply && rawReplyAction != null) {
            val convTitle = notification.extras
                ?.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)
                ?.toString()
                ?.trim()
                ?: ""
            val (groupName, senderName) = extractGroupAndSender(convTitle, titleInMemory)
            cacheReplyAction(
                alertId,
                rawReplyAction,
                LiveReplyContext(
                    sender = senderName,
                    groupName = groupName,
                    messagePreview = textInMemory.trim().take(240)
                )
            )
        }
        val replyCat = classifyReplyCategory(combinedInMemory)

        // Always log metadata (even silenced ones so Today shows "12 promos silenced")
        appendMetadataEvent(
            alertId = alertId,
            pkg = pkg,
            sourceLabel = friendlyAppLabel(pkg, isOwnTest, testPkgOverride),
            eventType = eventType,
            senderTier = senderTier,
            urgency = urgency,
            touch = effectiveTouch,
            reason = reason,
            replyCategory = replyCat,
            canReply = allowReply,
            silenced = silenced
        )

        if (silenced) return

        // Choose pattern based on user's feel mode: "simple" (Touch Ringtones) vs "pro" (HapticLang)
        val feelMode = config.optString("feelMode", "simple")
        val importanceName = if (urgency == "high") "important" else "normal"
        val patternKey = if (feelMode == "simple") {
            "touch_${effectiveTouch}_$importanceName"
        } else {
            "${eventType}_${senderTier}_${urgency}"
        }

        val rawPatternMap = loadCompiledPattern(patternKey)
            ?: loadCompiledPattern("${eventType}_${senderTier}_${urgency}")
            ?: return

        val patternMap = rawPatternMap.toMutableMap()
        // Always use USAGE_ALARM for non-silenced alerts so Android 15 / OxygenOS
        // fires normal notifications immediately while the screen is off (never deferred/batched).
        patternMap["usage"] = "alarm"

        // Apply live Environmental Conditions (Quiet / Pocket / Walking / Noisy / Auto)
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        val screenOff = pm?.isInteractive == false
        val envSetting = config.optString("envContext", "auto")
        val effectiveEnv = if (envSetting == "auto") {
            if (screenOff) "pocket" else "quiet"
        } else {
            envSetting
        }
        applyEnvironmentScaling(patternMap, effectiveEnv, urgency == "high")

        // Use a short 160ms lead-in (just past the OEM notification sound chime)
        // on our dedicated WakeLock worker thread — NEVER mainHandler.postDelayed!
        playWithWakeLock(patternMap, delayMs = if (isOwnTest) 60L else 160L)
    }

    @Suppress("UNCHECKED_CAST")
    private fun applyEnvironmentScaling(
        patternMap: MutableMap<String, Any>,
        env: String,
        isUrgent: Boolean
    ) {
        val rawSegs = patternMap["segments"] as? List<Map<String, Any>> ?: return
        val ampMult = when (env) {
            "quiet" -> if (isUrgent) 0.92 else 0.78
            "pocket" -> 1.24
            "walking" -> 1.30
            "noisy" -> 1.38
            else -> 1.0
        }
        val durMult = when (env) {
            "quiet" -> 0.95
            "pocket" -> 1.15
            "walking" -> 1.22
            "noisy" -> 1.28
            else -> 1.0
        }
        val scaled = rawSegs.map { seg ->
            val m = seg.toMutableMap()
            val start = ((seg["startMs"] as? Number)?.toDouble() ?: 0.0) * durMult
            val dur = (((seg["durationMs"] as? Number)?.toDouble() ?: 70.0) * durMult).coerceIn(30.0, 420.0)
            val amp = (((seg["amplitude"] as? Number)?.toDouble() ?: 210.0) * ampMult).toInt().coerceIn(55, 255)
            m["startMs"] = start.toInt()
            m["durationMs"] = dur.toInt()
            m["amplitude"] = amp
            m
        }
        patternMap["segments"] = scaled
    }

    private fun playWithWakeLock(patternMap: Map<String, Any>, delayMs: Long) {
        val enqueuedAt = System.currentTimeMillis()
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager

        // Compute full pattern duration so WakeLock stays held until the LRA motor physically finishes!
        @Suppress("UNCHECKED_CAST")
        val segs = patternMap["segments"] as? List<Map<*, *>> ?: emptyList()
        var totalMs = 600L
        for (s in segs) {
            val end = ((s["startMs"] as? Number)?.toLong() ?: 0L) +
                ((s["durationMs"] as? Number)?.toLong() ?: 70L)
            if (end > totalMs) totalMs = end
        }
        val holdMs = (delayMs + totalMs + 650L).coerceIn(1500L, 6500L)

        // Acquire PARTIAL_WAKE_LOCK synchronously inside onNotificationPosted BEFORE returning
        // so Android 15 Doze cannot suspend CPU before our worker thread vibrates!
        val wakeLock = try {
            pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sparsh:relay_haptic")?.apply {
                setReferenceCounted(false)
                acquire(holdMs)
            }
        } catch (_: Throwable) {
            null
        }

        try {
            playExecutor.execute {
                try {
                    // Drop stale queued events (>4.5s old) so unlocking never replays an old burst!
                    if (System.currentTimeMillis() - enqueuedAt > 4500L) return@execute
                    if (delayMs > 0L) Thread.sleep(delayMs)
                    hapticEngine.playPattern(patternMap)
                    // Hold WakeLock while the physical LRA waveform executes so screen-off never cuts it short
                    Thread.sleep((totalMs + 250L).coerceAtMost(3600L))
                } catch (_: InterruptedException) {
                    // Clean shutdown
                } catch (_: Throwable) {
                    // Best-effort playback
                } finally {
                    try {
                        if (wakeLock?.isHeld == true) wakeLock.release()
                    } catch (_: Throwable) {}
                }
            }
        } catch (_: Throwable) {
            try {
                if (wakeLock?.isHeld == true) wakeLock.release()
            } catch (_: Throwable) {}
        }
    }

    private fun cacheReplyAction(
        alertId: String,
        action: Notification.Action,
        context: LiveReplyContext? = null
    ) {
        synchronized(replyActions) {
            replyActions[alertId] = action
            while (replyActions.size > 10) {
                val firstKey = replyActions.keys.firstOrNull() ?: break
                replyActions.remove(firstKey)
            }
        }
        if (context != null) {
            synchronized(replyContexts) {
                replyContexts[alertId] = context
                while (replyContexts.size > 10) {
                    val firstKey = replyContexts.keys.firstOrNull() ?: break
                    replyContexts.remove(firstKey)
                }
            }
        }
    }

    private fun extractGroupAndSender(convTitle: String, rawTitle: String): Pair<String, String> {
        val cleanTitle = rawTitle.trim()
        if (convTitle.isNotEmpty()) {
            // WhatsApp / Telegram group: EXTRA_CONVERSATION_TITLE = Group Name, EXTRA_TITLE = "Group: Sender" or "Sender"
            val sender = cleanTitle.removePrefix("$convTitle:").trim().ifEmpty { cleanTitle }
            return Pair(convTitle, sender)
        }
        val colonIdx = cleanTitle.indexOf(':')
        if (colonIdx > 1 && colonIdx < cleanTitle.length - 1) {
            val maybeGroup = cleanTitle.substring(0, colonIdx).trim()
            val maybeSender = cleanTitle.substring(colonIdx + 1).trim()
            return Pair(maybeGroup, maybeSender)
        }
        return Pair("", cleanTitle.ifEmpty { "Unknown sender" })
    }

    /// Strictly rejects promotional, marketing, company, OTP, or automated notifications
    /// so Sparsh NEVER offers a Reply button on brand/company/promo alerts!
    private fun isAutomatedOrPromoMessage(
        pkg: String,
        title: String,
        text: String,
        silenced: Boolean
    ): Boolean {
        if (silenced) return true
        val lowerTitle = title.lowercase(Locale.ROOT)
        val lowerAll = "$lowerTitle ${text.lowercase(Locale.ROOT)}"

        // Automated SMS shortcodes like AD-HDFCBK, VM-SWIGGY, JD-AMAZON, DM-AIRTEL
        if (Regex("^[a-z]{2}-[a-z0-9]{3,}").containsMatchIn(lowerTitle)) return true

        val promoBrandMarkers = listOf(
            "no-reply", "noreply", "support", "updates", "alerts", "official",
            "swiggy", "zomato", "amazon", "flipkart", "myntra", "phonepe", "paytm",
            "gpay", "hdfc", "icici", "sbi", "axis", "kotak", "airtel", "jio",
            "uber", "ola", "rapido", "blinkit", "zepto", "nykaa", "bookmyshow",
            "irctc", "makemytrip", "meesho", "cred", "lenskart", "dominos"
        )
        if (promoBrandMarkers.any { lowerTitle.contains(it) }) return true

        val marketingKeywords = listOf(
            "% off", "flat ", "discount", "cashback", "coupon", "promo code",
            "sale", "offer", "limited time", "order now", "shop now", "buy now",
            "unsubscribe", "t&c", "voucher", "reward", "win ", "deal", "otp",
            "verification code", "debited", "credited", "a/c", "shipped", "delivered"
        )
        if (marketingKeywords.any { lowerAll.contains(it) }) return true

        return false
    }

    private fun findReplyAction(notification: Notification): Notification.Action? {
        val actions = notification.actions ?: return null
        return actions.firstOrNull { act ->
            val inputs = act.remoteInputs
            inputs != null && inputs.isNotEmpty()
        }
    }

    private fun decodeFeelingFromText(rawText: String): List<Map<String, Any>>? {
        val m = zwFeelingRegex.find(rawText) ?: return null
        val chars = m.groupValues[1]
        if (chars.length < 8 || chars.length % 4 != 0) return null

        val bytes = mutableListOf<Int>()
        var i = 0
        while (i < chars.length) {
            val d0 = zwDigits.indexOf(chars[i])
            val d1 = zwDigits.indexOf(chars[i + 1])
            val d2 = zwDigits.indexOf(chars[i + 2])
            val d3 = zwDigits.indexOf(chars[i + 3])
            if (d0 < 0 || d1 < 0 || d2 < 0 || d3 < 0) return null
            bytes.add((d0 shl 6) or (d1 shl 4) or (d2 shl 2) or d3)
            i += 4
        }
        if (bytes.size < 2) return null
        val payload = bytes.subList(0, bytes.size - 1)
        val check = bytes.last()
        var acc = 42
        for (b in payload) acc = (acc * 31 + b) and 0xFF
        if (acc != check) return null

        val segs = mutableListOf<Map<String, Any>>()
        var cursor = 0
        for (b in payload) {
            val gapStep = (b shr 5) and 7
            val durStep = (b shr 2) and 7
            val strIdx = b and 3
            if (strIdx > 2) return null
            cursor += gapStep * 55
            val dur = 45 + durStep * 45
            val amp = when (strIdx) {
                0 -> 95
                1 -> 185
                else -> 255
            }
            segs.add(mapOf("startMs" to cursor, "durationMs" to dur, "amplitude" to amp))
            cursor += dur
        }
        return if (segs.isEmpty()) null else segs
    }

    /**
     * Parses live Google Maps turn-by-turn notification text strictly in RAM into
     * unmistakable directional LRA waveforms (never saves raw location or street names).
     */
    private fun parseGoogleMapsDirection(raw: String): Pair<String, List<Map<String, Any>>>? {
        val lower = raw.lowercase(Locale.US)
        return when {
            Regex("\\b(arrived|destination|reached)\\b").containsMatchIn(lower) ->
                "Arrived!" to listOf(
                    mapOf("startMs" to 0, "durationMs" to 90, "amplitude" to 150),
                    mapOf("startMs" to 150, "durationMs" to 110, "amplitude" to 210),
                    mapOf("startMs" to 320, "durationMs" to 220, "amplitude" to 255)
                )
            Regex("\\b(u-turn|u turn|turn around|make a u)\\b").containsMatchIn(lower) ->
                "U-Turn" to listOf(
                    mapOf("startMs" to 0, "durationMs" to 210, "amplitude" to 250),
                    mapOf("startMs" to 310, "durationMs" to 210, "amplitude" to 250)
                )
            Regex("\\b(left|slight left|sharp left|keep left)\\b").containsMatchIn(lower) ->
                "Turn Left" to listOf(
                    mapOf("startMs" to 0, "durationMs" to 65, "amplitude" to 180),
                    mapOf("startMs" to 140, "durationMs" to 240, "amplitude" to 255)
                )
            Regex("\\b(right|slight right|sharp right|keep right)\\b").containsMatchIn(lower) ->
                "Turn Right" to listOf(
                    mapOf("startMs" to 0, "durationMs" to 240, "amplitude" to 255),
                    mapOf("startMs" to 320, "durationMs" to 65, "amplitude" to 180)
                )
            Regex("\\b(straight|continue|head north|head south|head east|head west|proceed)\\b").containsMatchIn(lower) ->
                "Keep Straight" to listOf(
                    mapOf("startMs" to 0, "durationMs" to 140, "amplitude" to 215),
                    mapOf("startMs" to 140, "durationMs" to 100, "amplitude" to 140)
                )
            else -> null
        }
    }

    private fun isInQuietHours(config: JSONObject): Boolean {
        if (!config.optBoolean("quietEnabled", false)) return false
        val start = config.optInt("quietStartHour", 23)
        val end = config.optInt("quietEndHour", 7)
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return if (start > end) {
            hour >= start || hour < end
        } else {
            hour in start until end
        }
    }

    private fun isMoneyOrOtp(raw: String): Boolean {
        val lower = raw.lowercase(Locale.US)
        return Regex("\\b(otp|upi|debited|credited|a/c|acct|txn|transaction|bank|payment|rs\\.?|inr)\\b")
            .containsMatchIn(lower)
    }

    private fun buildReasonBucket(
        isFavourite: Boolean,
        isMoneySms: Boolean,
        eventType: String,
        ruleLevel: String,
        quietSilenced: Boolean,
        promoSilenced: Boolean,
        urgency: String
    ): String = when {
        quietSilenced -> "Quiet hours — silenced"
        promoSilenced && ruleLevel == "mute" -> "Muted by your rule"
        promoSilenced -> "Offer / promo — silenced"
        isFavourite -> "From your VIP person"
        isMoneySms -> "Money / OTP words"
        eventType == "call" -> "Incoming call"
        urgency == "high" -> "Urgent words detected"
        urgency == "normal" -> "Everyday update"
        else -> "Low priority"
    }

    private fun classifyReplyCategory(raw: String): String {
        val lower = raw.lowercase(Locale.US)
        return when {
            Regex("\\b(emergency|stuck|help|accident|hospital|urgent|asap)\\b").containsMatchIn(lower) -> "urgentHelp"
            Regex("\\b(where|reached|location|eta|coming|kahan|kidhar)\\b").containsMatchIn(lower) -> "location"
            Regex("\\b(call me|ring|phone|pick up|missed call)\\b").containsMatchIn(lower) -> "callRequest"
            Regex("\\b(meeting|standup|class|lecture|join|zoom|meet)\\b").containsMatchIn(lower) -> "meeting"
            Regex("\\b(thank|thanks|thx|shukriya)\\b").containsMatchIn(lower) -> "thanks"
            lower.contains("?") || Regex("\\b(done|ready|free|ok|can you)\\b").containsMatchIn(lower) -> "yesNo"
            else -> "general"
        }
    }

    private fun defaultTouchFor(pkg: String, eventType: String): String {
        return when (pkg.lowercase(Locale.US)) {
            "com.whatsapp", "com.whatsapp.w4b", "org.telegram.messenger",
            "com.google.android.apps.messaging", "com.android.mms" -> "bubblePop"
            "com.google.android.gm", "com.microsoft.office.outlook" -> "envelopeWave"
            "com.instagram.android", "com.snapchat.android" -> "heartbeat"
            "com.phonepe.app", "com.google.android.apps.nbu.paisa.user",
            "net.one97.paytm", "in.org.npci.upiapp", "com.dreamplug.androidapp" -> "chaChing"
            "in.swiggy.android", "com.application.zomato", "com.grofers.customerapp",
            "com.zeptoconsumerapp", "in.amazon.mshop.android.shopping",
            "com.flipkart.android" -> "doorbell"
            "com.google.android.apps.maps", "com.ubercab",
            "com.olacabs.customer", "com.rapido.passenger" -> "arrow"
            "com.slack", "com.microsoft.teams", "com.linkedin.android" -> "knock"
            "com.google.android.calendar", "com.google.android.deskclock" -> "tickTock"
            else -> when (eventType) {
                "call" -> "ringRing"
                "calendar" -> "tickTock"
                "message" -> "bubblePop"
                else -> "whisper"
            }
        }
    }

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

    private fun friendlyAppLabel(pkg: String, isOwnTest: Boolean, testOverride: String?): String {
        if (isOwnTest && testOverride == null) return "Sparsh Test"
        return try {
            val ai = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(ai).toString()
        } catch (_: Throwable) {
            when (pkg) {
                "com.whatsapp" -> "WhatsApp"
                "com.google.android.gm" -> "Gmail"
                "com.phonepe.app" -> "PhonePe"
                "in.swiggy.android" -> "Swiggy"
                else -> pkg.substringAfterLast('.')
            }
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
        alertId: String,
        pkg: String,
        sourceLabel: String,
        eventType: String,
        senderTier: String,
        urgency: String,
        touch: String,
        reason: String,
        replyCategory: String,
        canReply: Boolean,
        silenced: Boolean
    ) {
        try {
            val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
            sdf.timeZone = TimeZone.getTimeZone("UTC")
            val event = JSONObject()
                .put("alertId", alertId)
                .put("timestampIso", sdf.format(Date()))
                .put("pkg", pkg)
                .put("sourceLabel", sourceLabel)
                .put("eventType", eventType)
                .put("senderTier", senderTier)
                .put("urgency", urgency)
                .put("touch", touch)
                .put("reason", reason)
                .put("replyCategory", replyCategory)
                .put("canReply", canReply)
                .put("silenced", silenced)

            val file = File(filesDir, EVENTS_FILE)
            val lines = if (file.exists()) file.readLines().toMutableList() else mutableListOf()
            lines.add(event.toString())
            val trimmed = if (lines.size > 60) lines.takeLast(60) else lines
            file.writeText(trimmed.joinToString("\n"))
        } catch (_: Throwable) {
            // Non-fatal
        }
    }
}
