package com.sparsh.sparsh

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import org.json.JSONObject
import java.io.File
import java.time.Instant
import java.util.concurrent.Executors

/**
 * Universal HapticLang v1.0 Android Communication Layer Endpoint.
 *
 * Any external Android app (navigation, delivery, ride-hailing, accessibility) can broadcast:
 *   Action: com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC
 *   Package: com.sparsh.sparsh
 *   Extras:
 *     - extra_json (String): HapticLang v1.0 JSON payload, OR
 *     - direction ("ahead"|"left"|"right"|"behind"), urgency ("low"|"normal"|"high"),
 *       distance ("near"|"mid"|"far"), confirm (Boolean), caller_app (String), env (String)
 *
 * Sparsh compiles the semantic message for this phone's motor tier + environment, plays it
 * immediately under PARTIAL_WAKE_LOCK, logs the call, and broadcasts ACTION_PLAYED telemetry.
 */
class HapticLangReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_PLAY_SEMANTIC = "com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC"
        const val ACTION_PLAYED = "com.sparsh.hapticlang.ACTION_PLAYED"
        const val SDK_EVENTS_FILE = "sparsh_sdk_events.jsonl"
        private val executor = Executors.newSingleThreadExecutor()
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != ACTION_PLAY_SEMANTIC) return
        val appCtx = context.applicationContext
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

        val pendingResult = goAsync()
        executor.execute {
            val pm = appCtx.getSystemService(Context.POWER_SERVICE) as? PowerManager
            val wl = try {
                pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sparsh:hapticlang_sdk")
                    ?.apply { acquire(5000L) }
            } catch (_: Throwable) {
                null
            }
            try {
                val engine = HapticEngine(appCtx)
                val caps = engine.getCapabilities()
                val tier = (caps["detectedTier"] as? String) ?: "binary"
                val patternMap = compileNavigationPattern(
                    tier = tier,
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

                // Persist lightweight SDK log for Sparsh UI live feed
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

                // Broadcast telemetry callback back to caller app
                val reply = Intent(ACTION_PLAYED).apply {
                    putExtra("caller_app", callerApp)
                    putExtra("tier", tier)
                    putExtra("totalMs", totalMs)
                    putExtra("played", played)
                    putExtra("summary", summary)
                }
                appCtx.sendBroadcast(reply)
                Thread.sleep((totalMs + 200).coerceIn(300, 3800).toLong())
            } catch (_: Throwable) {
            } finally {
                try {
                    if (wl?.isHeld == true) wl.release()
                } catch (_: Throwable) {}
                pendingResult.finish()
            }
        }
    }

    private fun compileNavigationPattern(
        tier: String,
        urgency: String,
        direction: String,
        distance: String,
        confirm: Boolean,
        env: String
    ): Map<String, Any> {
        val (tempoMult, ampMult) = when (env) {
            "pocket" -> 1.15 to 1.20
            "walking" -> 1.12 to 1.15
            "noisy" -> 1.08 to 1.25
            else -> 1.0 to 0.90
        }
        val baseT = (70.0 * tempoMult).toInt().coerceAtLeast(if (tier == "binary") 60 else 50)
        val shortMs = (baseT * 0.85).toInt().coerceAtLeast(if (tier == "binary") 60 else 45)
        val longMs = (baseT * 3.2).toInt()
        val intraGap = (baseT * 1.35).toInt()
        val interGap = (baseT * 3.6).toInt()

        val slots = listOf(
            when (urgency) {
                "low" -> listOf("S") to 0.55
                "high" -> listOf("S", "S", "S") to 1.0
                else -> listOf("L") to 0.78
            },
            when (direction) {
                "ahead" -> listOf("L") to 0.80
                "right" -> listOf("L", "S") to 0.88
                "behind" -> listOf("L", "L") to 0.94
                else -> listOf("S", "L") to 0.88
            },
            when (distance) {
                "mid" -> listOf("S", "S") to 0.75
                "far" -> listOf("S", "S", "S") to 0.60
                else -> listOf("S") to 0.95
            },
            if (confirm) (listOf("S", "L") to 0.92) else (listOf("S") to 0.55)
        )

        val segments = mutableListOf<Map<String, Any>>()
        var cursor = 0
        for ((gi, slot) in slots.withIndex()) {
            val (pulses, baseInt) = slot
            val amp = if (tier == "binary") 255 else ((0.25 + baseInt * 0.75) * ampMult * 255.0).toInt().coerceIn(45, 255)
            for ((pi, kind) in pulses.withIndex()) {
                val dur = if (kind == "L") longMs else shortMs
                segments.add(
                    mapOf(
                        "startMs" to cursor,
                        "durationMs" to dur,
                        "amplitude" to amp
                    )
                )
                cursor += dur
                if (pi < pulses.size - 1) cursor += intraGap
            }
            if (gi < slots.size - 1) cursor += interGap
        }

        return mapOf(
            "tier" to tier,
            "usage" to "alarm",
            "totalMs" to cursor,
            "baseUnitMsUsed" to baseT,
            "segments" to segments
        )
    }
}
