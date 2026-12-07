package com.sparsh.sparsh

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.os.BatteryManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import kotlin.math.sqrt

class HapticEngine(private val context: Context) {

    private val vibrator: Vibrator? by lazy {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    fun getCapabilities(): Map<String, Any?> {
        val vib = vibrator
        val hasVibrator = vib?.hasVibrator() == true
        val hasAmplitudeControl = if (hasVibrator) vib?.hasAmplitudeControl() == true else false

        val primitiveMap = mutableMapOf<String, Boolean>(
            "click" to false,
            "tick" to false,
            "thud" to false,
            "quick_rise" to false,
            "low_tick" to false,
            "spin" to false,
            "slow_rise" to false
        )

        var supportsComposition = false
        if (hasVibrator && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && vib != null) {
            supportsComposition = true
            val ids = intArrayOf(
                VibrationEffect.Composition.PRIMITIVE_CLICK,
                VibrationEffect.Composition.PRIMITIVE_TICK,
                VibrationEffect.Composition.PRIMITIVE_QUICK_RISE,
                VibrationEffect.Composition.PRIMITIVE_SLOW_RISE
            )
            val results = vib.arePrimitivesSupported(*ids)
            if (results.size == 4) {
                primitiveMap["click"] = results[0]
                primitiveMap["tick"] = results[1]
                primitiveMap["quick_rise"] = results[2]
                primitiveMap["slow_rise"] = results[3]
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val ids31 = intArrayOf(
                    VibrationEffect.Composition.PRIMITIVE_THUD,
                    VibrationEffect.Composition.PRIMITIVE_LOW_TICK,
                    VibrationEffect.Composition.PRIMITIVE_SPIN
                )
                val res31 = vib.arePrimitivesSupported(*ids31)
                if (res31.size == 3) {
                    primitiveMap["thud"] = res31[0]
                    primitiveMap["low_tick"] = res31[1]
                    primitiveMap["spin"] = res31[2]
                }
            }
        }

        val areEnvelopeEffectsSupported = if (hasVibrator && Build.VERSION.SDK_INT >= 36 && vib != null) {
            try {
                vib.areEnvelopeEffectsSupported()
            } catch (_: Throwable) {
                false
            }
        } else {
            false
        }

        val hasFrequencyControl = if (hasVibrator && Build.VERSION.SDK_INT >= 36 && vib != null) {
            try {
                vib.frequencyProfile != null || areEnvelopeEffectsSupported
            } catch (_: Throwable) {
                areEnvelopeEffectsSupported
            }
        } else {
            false
        }

        val resonantFrequencyHz: Double? = if (hasVibrator && Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && vib != null) {
            try {
                val f = vib.resonantFrequency
                if (f.isNaN() || f <= 0f) null else f.toDouble()
            } catch (_: Throwable) {
                null
            }
        } else {
            null
        }

        val coreRichPrimitives = (primitiveMap["click"] == true) &&
            (primitiveMap["tick"] == true) &&
            (primitiveMap["thud"] == true || primitiveMap["quick_rise"] == true)

        val detectedTier = when {
            !hasVibrator -> "none"
            hasAmplitudeControl && coreRichPrimitives -> "rich"
            hasAmplitudeControl -> "amplitude"
            else -> "binary"
        }

        return mapOf(
            "model" to Build.MODEL,
            "manufacturer" to Build.MANUFACTURER,
            "device" to Build.DEVICE,
            "sdkInt" to Build.VERSION.SDK_INT,
            "androidRelease" to Build.VERSION.RELEASE,
            "hasVibrator" to hasVibrator,
            "hasAmplitudeControl" to hasAmplitudeControl,
            "supportsComposition" to supportsComposition,
            "supportedPrimitives" to primitiveMap,
            "hasFrequencyControl" to hasFrequencyControl,
            "resonantFrequencyHz" to resonantFrequencyHz,
            "areEnvelopeEffectsSupported" to areEnvelopeEffectsSupported,
            "detectedTier" to detectedTier
        )
    }

    fun playPattern(pattern: Map<*, *>): Map<String, Any> {
        val vib = vibrator
        if (vib == null || !vib.hasVibrator()) {
            return mapOf("played" to false, "reason" to "no_vibrator")
        }

        val tier = (pattern["tier"] as? String) ?: "binary"
        val usage = (pattern["usage"] as? String) ?: "notification"
        @Suppress("UNCHECKED_CAST")
        val rawSegments = (pattern["segments"] as? List<Map<*, *>>) ?: emptyList()
        if (rawSegments.isEmpty()) {
            return mapOf("played" to false, "reason" to "empty_segments")
        }

        val sorted = rawSegments.sortedBy { (it["startMs"] as? Number)?.toLong() ?: 0L }

        // Use precision amplitude-modulated Waveform for Rich & Amplitude tiers so every
        // Short vs Long duration and silent gap is physically unmistakable on LRA motors
        // (OEM Composition primitives ignore custom pulse durations and collapse L into a brief tick).
        val timings = mutableListOf<Long>()
        val amplitudes = mutableListOf<Int>()
        var cursorMs = 0L

        for (seg in sorted) {
            val startMs = ((seg["startMs"] as? Number)?.toLong() ?: cursorMs).coerceAtLeast(cursorMs)
            val durMs = ((seg["durationMs"] as? Number)?.toLong() ?: 70L).coerceAtLeast(22L)
            val amp = ((seg["amplitude"] as? Number)?.toInt() ?: 220).coerceIn(18, 255)

            val gap = startMs - cursorMs
            if (timings.isEmpty()) {
                timings.add(gap)
                amplitudes.add(0)
            } else if (gap > 0L) {
                timings.add(gap.coerceAtLeast(65L))
                amplitudes.add(0)
            }

            // Bypass OxygenOS/Oplus prebaked click interceptor:
            // Oplus HAL replaces 1-2 short pulses (<=80ms) with a generic 45ms prebaked click.
            // Expanding short pulses into a 3-step sculpted micro-envelope (rise -> peak -> tail)
            // forces OxygenOS to render our authentic precision LRA waveform!
            if (tier != "binary" && vib.hasAmplitudeControl() && durMs <= 85L && sorted.size <= 3) {
                val riseAmp = (amp * 0.65).toInt().coerceIn(18, 255)
                val tailAmp = (amp * 0.55).toInt().coerceIn(18, 255)
                timings.add(28L); amplitudes.add(riseAmp)
                timings.add((durMs - 20L).coerceAtLeast(36L)); amplitudes.add(amp)
                timings.add(26L); amplitudes.add(tailAmp)
            } else {
                timings.add(durMs)
                amplitudes.add(amp)
            }
            cursorMs = startMs + durMs
        }

        val effect = if (tier != "binary" && vib.hasAmplitudeControl()) {
            VibrationEffect.createWaveform(timings.toLongArray(), amplitudes.toIntArray(), -1)
        } else {
            VibrationEffect.createWaveform(timings.toLongArray(), -1)
        }

        // Cancel any previous vibration and use USAGE_ALARM for foreground playback so
        // OxygenOS 15 NEVER drops it with ignored_for_higher_importance!
        try {
            vib.cancel()
        } catch (_: Throwable) {}

        val startWall = System.currentTimeMillis()
        val effectiveUsage = if (usage == "notification") "alarm" else usage
        vibrateWithUsage(vib, effect, effectiveUsage)
        val actualMode = when {
            tier == "rich" && vib.hasAmplitudeControl() -> "rich_envelope_waveform"
            tier != "binary" && vib.hasAmplitudeControl() -> "amplitude_waveform"
            else -> "binary_waveform"
        }
        return mapOf("played" to true, "mode" to actualMode, "scheduledAtMs" to startWall)
    }

    private fun buildCompositionOrNull(vib: Vibrator, sorted: List<Map<*, *>>): VibrationEffect? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val primitives = mutableListOf<Triple<Int, Float, Int>>() // (primitiveId, scale, delayMs)
        var prevEnd = 0L

        for ((index, seg) in sorted.withIndex()) {
            val primName = seg["primitive"] as? String ?: return null
            val primId = mapPrimitiveId(primName) ?: return null
            if (!vib.areAllPrimitivesSupported(primId)) return null

            val startMs = ((seg["startMs"] as? Number)?.toLong() ?: 0L).coerceAtLeast(0L)
            val durMs = ((seg["durationMs"] as? Number)?.toLong() ?: 60L).coerceAtLeast(10L)
            val scale = ((seg["primitiveScale"] as? Number)?.toFloat()
                ?: (((seg["amplitude"] as? Number)?.toFloat() ?: 200f) / 255f)).coerceIn(0.1f, 1.0f)
            val delay = if (index == 0) startMs.toInt() else (startMs - prevEnd).coerceAtLeast(20L).toInt()
            primitives.add(Triple(primId, scale, delay))
            prevEnd = startMs + durMs
        }

        val composition = VibrationEffect.startComposition()
        for ((primId, scale, delay) in primitives) {
            composition.addPrimitive(primId, scale, delay)
        }
        return composition.compose()
    }

    private fun mapPrimitiveId(name: String): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return when (name) {
            "click" -> VibrationEffect.Composition.PRIMITIVE_CLICK
            "tick" -> VibrationEffect.Composition.PRIMITIVE_TICK
            "quick_rise" -> VibrationEffect.Composition.PRIMITIVE_QUICK_RISE
            "slow_rise" -> VibrationEffect.Composition.PRIMITIVE_SLOW_RISE
            "thud" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) VibrationEffect.Composition.PRIMITIVE_THUD else null
            "low_tick" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) VibrationEffect.Composition.PRIMITIVE_LOW_TICK else null
            "spin" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) VibrationEffect.Composition.PRIMITIVE_SPIN else null
            else -> null
        }
    }

    private fun vibrateWithUsage(vib: Vibrator, effect: VibrationEffect, usage: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val usageFlag = when (usage) {
                "alarm" -> VibrationAttributes.USAGE_ALARM
                "touch" -> VibrationAttributes.USAGE_TOUCH
                "communication" -> VibrationAttributes.USAGE_COMMUNICATION_REQUEST
                else -> VibrationAttributes.USAGE_NOTIFICATION
            }
            val attrs = VibrationAttributes.Builder().setUsage(usageFlag).build()
            vib.vibrate(effect, attrs)
        } else {
            val audioUsage = when (usage) {
                "alarm" -> AudioAttributes.USAGE_ALARM
                "touch" -> AudioAttributes.USAGE_ASSISTANCE_SONIFICATION
                "communication" -> AudioAttributes.USAGE_NOTIFICATION_COMMUNICATION_INSTANT
                else -> AudioAttributes.USAGE_NOTIFICATION
            }
            @Suppress("DEPRECATION")
            val attrs = AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setUsage(audioUsage)
                .build()
            @Suppress("DEPRECATION")
            vib.vibrate(effect, attrs)
        }
    }

    fun cancel() {
        vibrator?.cancel()
    }

    fun scheduleDelayedTest(delayMs: Long, pattern: Map<*, *>) {
        mainHandler.postDelayed({
            playPattern(pattern)
        }, delayMs.coerceIn(500L, 15000L))
    }

    fun getBatteryPercent(): Int {
        val bm = context.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
        return bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)?.coerceIn(0, 100) ?: -1
    }

    /**
     * Decoding Level C (Physical Vibration Verification — Haptic Echo):
     * Plays a crisp calibration pulse while sampling TYPE_LINEAR_ACCELERATION and
     * reports real measured peak physical acceleration (m/s^2) and sample count.
     */
    fun runHapticEchoCheck(onComplete: (Map<String, Any>) -> Unit) {
        val vib = vibrator
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val acc = sm?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (vib == null || !vib.hasVibrator() || sm == null || acc == null) {
            onComplete(mapOf("supported" to false, "reason" to "sensor_or_vibrator_unavailable"))
            return
        }

        // High-pass delta between consecutive raw accelerometer samples (avoids low-pass filter on TYPE_LINEAR_ACCELERATION)
        var prevX: Double? = null
        var prevY: Double? = null
        var prevZ: Double? = null
        var peakAccel = 0.0
        var baselinePeak = 0.0
        var sampleCount = 0
        val startMs = System.currentTimeMillis()

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null) return
                val x = event.values[0].toDouble()
                val y = event.values[1].toDouble()
                val z = event.values[2].toDouble()
                val px = prevX
                val py = prevY
                val pz = prevZ
                prevX = x
                prevY = y
                prevZ = z
                if (px == null || py == null || pz == null) return

                val dx = x - px
                val dy = y - py
                val dz = z - pz
                val deltaMag = sqrt(dx * dx + dy * dy + dz * dz)
                sampleCount++
                val elapsed = System.currentTimeMillis() - startMs
                if (elapsed < 180L) {
                    if (deltaMag > baselinePeak) baselinePeak = deltaMag
                } else {
                    if (deltaMag > peakAccel) peakAccel = deltaMag
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        // 5000us (200 Hz) complies with Android 12+ sensor rate limits without extra permissions
        sm.registerListener(listener, acc, 5000)

        // Wait 200ms for quiet baseline, then fire a 250ms full-amplitude pulse
        mainHandler.postDelayed({
            val effect = if (vib.hasAmplitudeControl()) {
                VibrationEffect.createOneShot(250L, 255)
            } else {
                VibrationEffect.createOneShot(250L, VibrationEffect.DEFAULT_AMPLITUDE)
            }
            vibrateWithUsage(vib, effect, "notification")
        }, 200L)

        mainHandler.postDelayed({
            sm.unregisterListener(listener)
            val detected = peakAccel > (baselinePeak + 0.15)
            onComplete(
                mapOf(
                    "supported" to true,
                    "detected" to detected,
                    "baselinePeakMs2" to ((baselinePeak * 100).toInt() / 100.0),
                    "vibrationPeakMs2" to ((peakAccel * 100).toInt() / 100.0),
                    "sampleCount" to sampleCount
                )
            )
        }, 620L)
    }

    /**
     * Objective Hardware Self-Decode Benchmark (No Humans Required):
     * Plays ANY full compiled HapticLang pattern while sampling the accelerometer at 200 Hz,
     * segments physical vibration bursts back into (startMs, durationMs, peakAccel), and returns
     * them to Flutter so CompiledPatternDecoder can score rendered-vs-intended semantic fidelity.
     */
    fun runSelfDecodeBenchmark(pattern: Map<*, *>, onComplete: (Map<String, Any>) -> Unit) {
        val vib = vibrator
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val acc = sm?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (vib == null || !vib.hasVibrator() || sm == null || acc == null) {
            onComplete(mapOf("supported" to false, "reason" to "sensor_or_vibrator_unavailable"))
            return
        }

        val expectedTotalMs = ((pattern["totalMs"] as? Number)?.toLong() ?: 1200L).coerceIn(300L, 4500L)
        val baselineWindowMs = 260L
        val samples = mutableListOf<Pair<Long, Double>>()
        var prevX: Double? = null
        var prevY: Double? = null
        var prevZ: Double? = null
        val startMs = System.currentTimeMillis()

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null) return
                val x = event.values[0].toDouble()
                val y = event.values[1].toDouble()
                val z = event.values[2].toDouble()
                val px = prevX
                val py = prevY
                val pz = prevZ
                prevX = x
                prevY = y
                prevZ = z
                if (px == null || py == null || pz == null) return
                val dx = x - px
                val dy = y - py
                val dz = z - pz
                val mag = sqrt(dx * dx + dy * dy + dz * dz)
                val t = System.currentTimeMillis() - startMs
                synchronized(samples) {
                    samples.add(t to mag)
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        // 5000us (200 Hz) complies with Android 12+ limits without HIGH_SAMPLING_RATE_SENSORS
        sm.registerListener(listener, acc, 5000)

        mainHandler.postDelayed({
            playPattern(pattern)
        }, baselineWindowMs)

        mainHandler.postDelayed({
            sm.unregisterListener(listener)
            val snap = synchronized(samples) { samples.toList() }

            // Compute a 22ms sliding-window RMS envelope to eliminate 150Hz/200Hz beat aliasing
            val env = mutableListOf<Pair<Long, Double>>()
            var winStart = 0
            for (i in snap.indices) {
                val ti = snap[i].first
                while (winStart < i && ti - snap[winStart].first > 22L) {
                    winStart++
                }
                var sumSq = 0.0
                val count = (i - winStart + 1).coerceAtLeast(1)
                for (j in winStart..i) {
                    val v = snap[j].second
                    sumSq += v * v
                }
                env.add(ti to sqrt(sumSq / count))
            }

            val baselineVals = env.filter { it.first in 30L..(baselineWindowMs - 30L) }.map { it.second }
            val baselineMean = if (baselineVals.isEmpty()) 0.04 else baselineVals.average()
            val baselinePeak = baselineVals.maxOrNull() ?: 0.08
            val activeEnv = env.filter { it.first >= baselineWindowMs }
            val overallPeak = activeEnv.maxOfOrNull { it.second } ?: 0.0

            // Robust threshold using noise-floor + 75th-percentile active energy (immune to single spikes!)
            val aboveNoise = activeEnv.map { it.second }.filter { it > baselinePeak * 1.6 + 0.06 }.sorted()
            val p75 = if (aboveNoise.isEmpty()) overallPeak else aboveNoise[(aboveNoise.size * 3) / 4]
            val onThreshold = (baselinePeak * 2.0 + 0.09).coerceAtLeast(baselineMean + (p75 - baselineMean) * 0.34)
            val offThreshold = (baselinePeak * 1.45 + 0.05).coerceAtLeast(onThreshold * 0.62)

            // Hysteresis burst detector with clean silence separation
            val rawBursts = mutableListOf<Triple<Long, Long, Double>>() // start, end, peak
            var inBurst = false
            var bStart = 0L
            var bEnd = 0L
            var bPeak = 0.0
            for ((t, valRms) in activeEnv) {
                val rel = t - baselineWindowMs
                if (!inBurst) {
                    if (valRms >= onThreshold) {
                        inBurst = true
                        bStart = rel
                        bEnd = rel
                        bPeak = valRms
                    }
                } else {
                    if (valRms >= offThreshold) {
                        bEnd = rel
                        if (valRms > bPeak) bPeak = valRms
                    } else if (rel - bEnd >= 38L) {
                        if (bEnd - bStart >= 24L) {
                            rawBursts.add(Triple(bStart.coerceAtLeast(0L), bEnd, bPeak))
                        }
                        inBurst = false
                    }
                }
            }
            if (inBurst && (bEnd - bStart >= 24L)) {
                rawBursts.add(Triple(bStart.coerceAtLeast(0L), bEnd, bPeak))
            }

            val measuredSegs = rawBursts.map { (s, e, pk) ->
                mapOf(
                    "startMs" to s.toInt(),
                    "durationMs" to (e - s).toInt().coerceAtLeast(28),
                    "peakAccelMs2" to ((pk * 100).toInt() / 100.0)
                )
            }
            val snrRatio = if (baselineMean > 0.001) (overallPeak / baselineMean) else 0.0
            onComplete(
                mapOf(
                    "supported" to true,
                    "sampleCount" to snap.size,
                    "baselinePeakMs2" to ((baselinePeak * 100).toInt() / 100.0),
                    "vibrationPeakMs2" to ((overallPeak * 100).toInt() / 100.0),
                    "snrRatio" to ((snrRatio * 10).toInt() / 10.0),
                    "measuredSegments" to measuredSegs
                )
            )
        }, baselineWindowMs + expectedTotalMs + 450L)
    }
}
