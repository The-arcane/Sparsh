package com.sparsh.sparsh

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import org.json.JSONObject
import java.io.File
import java.time.Instant
import java.util.concurrent.atomic.AtomicLong

/**
 * Universal HapticLang v1.0 Android Communication Layer Endpoint.
 *
 * Non-blocking, instantly interruptible playback:
 * - Cancels any previous vibration immediately so rapid taps in PocketPilot Nav NEVER loop or queue-stack.
 * - Distinct per-direction sculpted envelopes so Left / Right / Straight / U-Turn / Arrived feel unmistakable.
 */
class HapticLangReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_PLAY_SEMANTIC = "com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC"
        const val ACTION_PLAYED = "com.sparsh.hapticlang.ACTION_PLAYED"
        const val SDK_EVENTS_FILE = "sparsh_sdk_events.jsonl"
        private val mainHandler = Handler(Looper.getMainLooper())
        private val latestReqId = AtomicLong(0L)
        @Volatile
        private var activeWakeLock: PowerManager.WakeLock? = null
        private var releaseRunnable: Runnable? = null
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != ACTION_PLAY_SEMANTIC) return
        val appCtx = context.applicationContext
        val reqId = latestReqId.incrementAndGet()
        val callerApp = intent.getStringExtra("caller_app") ?: "External App"
        val envStr = intent.getStringExtra("env") ?: "quiet"
        val rawJson = intent.getStringExtra("extra_json")

        val category: String
        val urgency: String
        val direction: String
        val distance: String
        val confirm: Boolean

        if (!rawJson.isNullOrBlank()) {
            val parsed = try {
                JSONObject(rawJson)
            } catch (_: Throwable) {
                null
            }
            val fields = parsed?.optJSONObject("fields")
            category = parsed?.optString("category", "navigation") ?: "navigation"
            urgency = parsed?.optString("urgency", "normal") ?: "normal"
            direction = fields?.optString("direction", "left") ?: "left"
            distance = fields?.optString("distanceBand", "near") ?: "near"
            confirm = fields?.optBoolean("confirm", true) ?: true
        } else {
            category = intent.getStringExtra("category") ?: "navigation"
            urgency = intent.getStringExtra("urgency") ?: "high"
            direction = intent.getStringExtra("direction") ?: "left"
            distance = intent.getStringExtra("distance") ?: "near"
            confirm = intent.getBooleanExtra("confirm", true)
        }

        val engine = HapticEngine(appCtx)
        // Cancel any currently playing vibration immediately (prevents queue backlog / loop feel!)
        engine.cancel()

        val pm = appCtx.getSystemService(Context.POWER_SERVICE) as? PowerManager
        try {
            releaseRunnable?.let { mainHandler.removeCallbacks(it) }
            if (activeWakeLock?.isHeld == true) activeWakeLock?.release()
            activeWakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sparsh:hapticlang_sdk")
                ?.apply { acquire(2600L) }
        } catch (_: Throwable) {}

        val caps = engine.getCapabilities()
        val tier = (caps["detectedTier"] as? String) ?: "binary"
        val patternMap = compileDistinctPattern(
            tier = tier,
            category = category,
            urgency = urgency,
            direction = direction,
            distance = distance,
            confirm = confirm,
            env = envStr
        )
        val playRes = engine.playPattern(patternMap)
        val totalMs = (patternMap["totalMs"] as? Number)?.toInt() ?: 0
        val played = (playRes["played"] as? Boolean) == true

        val summary = if (category == "navigation") {
            "Turn ${direction.replaceFirstChar { it.uppercase() }} · ${urgency.replaceFirstChar { it.uppercase() }} · ${distance.uppercase()}${if (confirm) " · Confirm" else ""}"
        } else {
            "${category.replaceFirstChar { it.uppercase() }} · ${urgency.uppercase()}"
        }

        // Schedule clean WakeLock release (cancellable on next call)
        val releaser = Runnable {
            if (latestReqId.get() == reqId) {
                try {
                    if (activeWakeLock?.isHeld == true) activeWakeLock?.release()
                } catch (_: Throwable) {}
            }
        }
        releaseRunnable = releaser
        mainHandler.postDelayed(releaser, (totalMs + 220).coerceIn(300, 2400).toLong())

        // Write lightweight log & broadcast callback back to caller
        try {
            val logObj = JSONObject().apply {
                put("timestampIso", Instant.now().toString())
                put("callerApp", callerApp)
                put("category", category)
                put("urgency", urgency)
                put("direction", direction)
                put("distance", distance)
                put("confirm", confirm)
                put("tier", tier)
                put("totalMs", totalMs)
                put("summary", summary)
                put("played", played)
            }
            val file = File(appCtx.filesDir, SDK_EVENTS_FILE)
            val existing = if (file.exists()) file.readLines().takeLast(24) else emptyList()
            file.writeText((existing + logObj.toString()).joinToString("\n"))
        } catch (_: Throwable) {}

        val reply = Intent(ACTION_PLAYED).apply {
            putExtra("caller_app", callerApp)
            putExtra("tier", tier)
            putExtra("totalMs", totalMs)
            putExtra("played", played)
            putExtra("summary", summary)
        }
        appCtx.sendBroadcast(reply)
    }

    private fun compileDistinctPattern(
        tier: String,
        category: String,
        urgency: String,
        direction: String,
        distance: String,
        confirm: Boolean,
        env: String
    ): Map<String, Any> {
        val ampMult = when (env) {
            "pocket" -> 1.15
            "walking" -> 1.10
            "noisy" -> 1.25
            else -> 0.90
        }
        val urgScale = when (urgency) {
            "low" -> 0.58
            "high" -> 1.0
            else -> 0.80
        }

        fun scaleAmp(base: Int): Int {
            if (tier == "binary") return 255
            return (base * urgScale * ampMult).toInt().coerceIn(50, 255)
        }

        val segments = mutableListOf<Map<String, Any>>()
        var cursor = 0
        fun add(gap: Int, dur: Int, baseAmp: Int) {
            cursor += gap
            segments.add(
                mapOf(
                    "startMs" to cursor,
                    "durationMs" to dur,
                    "amplitude" to scaleAmp(baseAmp)
                )
            )
            cursor += dur
        }

        if (category == "confirmation") {
            // Arrived / Positive: 3 sparkling ascending pulses
            add(0, 55, 110)
            add(85, 85, 180)
            add(90, 175, 255)
        } else {
            // Distinct primary directional signature FIRST so Left/Right/Straight/U-Turn feel worlds apart!
            when (direction) {
                "left" -> {
                    // Tap-Tap -> Rising Sweep (Left)
                    add(0, 42, 140)
                    add(70, 42, 175)
                    add(90, 230, 255)
                }
                "right" -> {
                    // Heavy Anchor -> Crisp Falling Double-Tap (Right)
                    add(0, 230, 255)
                    add(100, 45, 165)
                    add(70, 45, 115)
                }
                "behind" -> {
                    // Two Booming Heavy Thuds (U-Turn)
                    add(0, 260, 255)
                    add(130, 260, 255)
                }
                else -> {
                    // Smooth Steady Forward Glide (Straight)
                    add(0, 175, 165)
                }
            }

            // Crisp distance tail cue (clearly separated by 180ms gap)
            when (distance) {
                "near" -> {
                    add(170, 45, 240)
                    add(65, 45, 255)
                }
                "mid" -> {
                    add(175, 65, 160)
                }
                else -> {
                    add(185, 45, 95)
                }
            }

            // Optional confirmation chirp
            if (confirm) {
                add(140, 110, 225)
            }
        }

        return mapOf(
            "tier" to tier,
            "usage" to "alarm",
            "totalMs" to cursor,
            "baseUnitMsUsed" to 70,
            "segments" to segments
        )
    }
}
