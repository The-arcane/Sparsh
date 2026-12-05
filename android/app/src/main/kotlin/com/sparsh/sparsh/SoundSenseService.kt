package com.sparsh.sparsh

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sqrt

/**
 * On-device Sound Sense foreground service for deaf and hard-of-hearing users.
 * Analyses 16 kHz microphone frames strictly in RAM (ZERO bytes saved, ZERO internet)
 * using Goertzel frequency-band energy + impulse tracking to detect:
 *  - Smoke / Fire Alarm (sustained 2.6–3.8 kHz tonal beep) -> SOS touch
 *  - Doorbell Chime (harmonic 850–1900 Hz ring) -> Doorbell touch
 *  - Door Knock / Loud Bang (sharp percussive impulses) -> Knock touch
 *  - Baby Cry / Urgent Voice (sustained 380–850 Hz envelope) -> Heartbeat touch
 */
class SoundSenseService : Service() {

    companion object {
        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var eventSink: EventChannel.EventSink? = null

        private const val CHANNEL_ID = "sparsh_sound_sense"
        private const val NOTIF_ID = 2042
        private const val SAMPLE_RATE = 16000
    }

    private var workerThread: Thread? = null
    @Volatile
    private var shouldRun = false
    private val mainHandler = Handler(Looper.getMainLooper())
    private lateinit var hapticEngine: HapticEngine

    override fun onCreate() {
        super.onCreate()
        hapticEngine = HapticEngine(applicationContext)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED
        ) {
            stopSelf()
            return START_NOT_STICKY
        }

        startForegroundNotification()
        if (!shouldRun) {
            shouldRun = true
            isRunning = true
            workerThread = Thread(::runAudioLoop, "sparsh-sound-sense").apply { start() }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        shouldRun = false
        isRunning = false
        workerThread?.interrupt()
        workerThread = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startForegroundNotification() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "Sparsh Sound Sense",
                NotificationManager.IMPORTANCE_LOW
            )
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notif = builder
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("Sparsh Sound Sense is listening")
            .setContentText("On-device only · never recorded or uploaded")
            .setOngoing(true)
            .build()
        startForeground(NOTIF_ID, notif)
    }

    private fun runAudioLoop() {
        val frameSize = 2048 // ~128 ms per frame at 16 kHz
        val minBuf = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(frameSize * 2)

        val recorder = try {
            AudioRecord(
                MediaRecorder.AudioSource.MIC,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minBuf
            )
        } catch (_: Throwable) {
            isRunning = false
            stopSelf()
            return
        }

        if (recorder.state != AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            isRunning = false
            stopSelf()
            return
        }

        val buffer = ShortArray(frameSize)
        var lastTriggerMs = 0L
        var alarmStreak = 0
        var chimeStreak = 0
        var cryStreak = 0
        val knockTimestamps = ArrayDeque<Long>()

        try {
            recorder.startRecording()
            while (shouldRun && !Thread.currentThread().isInterrupted) {
                val read = recorder.read(buffer, 0, frameSize)
                if (read <= 0) continue

                var sumSq = 0.0
                var peak = 0
                for (i in 0 until read) {
                    val v = buffer[i].toDouble()
                    sumSq += v * v
                    val av = abs(buffer[i].toInt())
                    if (av > peak) peak = av
                }
                val rms = sqrt(sumSq / read) / 32768.0
                val now = System.currentTimeMillis()

                // Emit gentle level meter for live UI visualization
                emitEvent(mapOf("type" to "level", "rms" to rms.coerceIn(0.0, 1.0)))

                if (rms < 0.055) {
                    alarmStreak = (alarmStreak - 1).coerceAtLeast(0)
                    chimeStreak = (chimeStreak - 1).coerceAtLeast(0)
                    cryStreak = (cryStreak - 1).coerceAtLeast(0)
                    continue
                }

                // Goertzel band energies (normalized)
                val eAlarm = goertzelPower(buffer, read, 3100.0) + goertzelPower(buffer, read, 3400.0)
                val eChime = goertzelPower(buffer, read, 1100.0) + goertzelPower(buffer, read, 1500.0)
                val eCry = goertzelPower(buffer, read, 480.0) + goertzelPower(buffer, read, 680.0)
                val totalBand = (eAlarm + eChime + eCry + 1e-6)

                val alarmRatio = eAlarm / totalBand
                val chimeRatio = eChime / totalBand
                val cryRatio = eCry / totalBand

                // Impulse / knock detector (sharp peak-to-RMS crest factor)
                val crest = (peak / 32768.0) / (rms + 1e-6)
                if (rms > 0.09 && crest > 4.2) {
                    knockTimestamps.addLast(now)
                    while (knockTimestamps.isNotEmpty() && now - knockTimestamps.first() > 1400L) {
                        knockTimestamps.removeFirst()
                    }
                }

                if (alarmRatio > 0.52 && rms > 0.08) alarmStreak++ else alarmStreak = 0
                if (chimeRatio > 0.50 && rms > 0.07) chimeStreak++ else chimeStreak = 0
                if (cryRatio > 0.55 && rms > 0.09) cryStreak++ else cryStreak = 0

                if (now - lastTriggerMs < 2600L) continue

                when {
                    alarmStreak >= 3 -> {
                        lastTriggerMs = now
                        alarmStreak = 0
                        triggerSoundTouch("alarm", "Smoke / Fire Alarm", "sos")
                    }
                    chimeStreak >= 3 -> {
                        lastTriggerMs = now
                        chimeStreak = 0
                        triggerSoundTouch("doorbell", "Doorbell Chime", "doorbell")
                    }
                    knockTimestamps.size >= 2 -> {
                        lastTriggerMs = now
                        knockTimestamps.clear()
                        triggerSoundTouch("knock", "Door Knock / Loud Bang", "knock")
                    }
                    cryStreak >= 5 -> {
                        lastTriggerMs = now
                        cryStreak = 0
                        triggerSoundTouch("cry", "Baby Cry / Urgent Call", "heartbeat")
                    }
                }
            }
        } catch (_: Throwable) {
            // Stopped cleanly
        } finally {
            try {
                recorder.stop()
            } catch (_: Throwable) {}
            recorder.release()
            isRunning = false
        }
    }

    private fun goertzelPower(samples: ShortArray, len: Int, targetHz: Double): Double {
        val k = (0.5 + (len * targetHz) / SAMPLE_RATE).toInt()
        val omega = (2.0 * PI * k) / len
        val coeff = 2.0 * cos(omega)
        var q0: Double
        var q1 = 0.0
        var q2 = 0.0
        for (i in 0 until len) {
            q0 = coeff * q1 - q2 + (samples[i] / 32768.0)
            q2 = q1
            q1 = q0
        }
        return (q1 * q1 + q2 * q2 - q1 * q2 * coeff).coerceAtLeast(0.0)
    }

    private fun triggerSoundTouch(soundId: String, label: String, touch: String) {
        val segs = when (touch) {
            "sos" -> listOf(
                mapOf("startMs" to 0, "durationMs" to 220, "amplitude" to 255),
                mapOf("startMs" to 310, "durationMs" to 220, "amplitude" to 255),
                mapOf("startMs" to 620, "durationMs" to 340, "amplitude" to 255)
            )
            "doorbell" -> listOf(
                mapOf("startMs" to 0, "durationMs" to 140, "amplitude" to 250),
                mapOf("startMs" to 250, "durationMs" to 320, "amplitude" to 145)
            )
            "knock" -> listOf(
                mapOf("startMs" to 0, "durationMs" to 100, "amplitude" to 240),
                mapOf("startMs" to 220, "durationMs" to 100, "amplitude" to 240)
            )
            else -> listOf(
                mapOf("startMs" to 0, "durationMs" to 85, "amplitude" to 235),
                mapOf("startMs" to 145, "durationMs" to 65, "amplitude" to 155),
                mapOf("startMs" to 460, "durationMs" to 85, "amplitude" to 240),
                mapOf("startMs" to 605, "durationMs" to 65, "amplitude" to 155)
            )
        }
        hapticEngine.playPattern(mapOf("tier" to "rich", "usage" to "alarm", "segments" to segs))
        emitEvent(
            mapOf(
                "type" to "detected",
                "soundId" to soundId,
                "label" to label,
                "touch" to touch,
                "timestampMs" to System.currentTimeMillis()
            )
        )
    }

    private fun emitEvent(map: Map<String, Any>) {
        mainHandler.post {
            try {
                eventSink?.success(map)
            } catch (_: Throwable) {}
        }
    }
}
