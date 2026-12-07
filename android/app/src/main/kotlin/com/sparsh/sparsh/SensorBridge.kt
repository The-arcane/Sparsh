package com.sparsh.sparsh

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import kotlin.math.log10
import kotlin.math.sqrt

class HeadingStreamHandler(private val context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private var sensorManager: SensorManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private var lastAccuracy: Int = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
    private var lastEmitMs: Long = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val rot = sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rot != null) {
            sensorManager?.registerListener(this, rot, SensorManager.SENSOR_DELAY_UI)
        } else {
            events?.success(mapOf("azimuthDeg" to null, "accuracy" to 0, "available" to false))
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager?.unregisterListener(this)
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null || event.sensor.type != Sensor.TYPE_ROTATION_VECTOR) return
        val now = System.currentTimeMillis()
        if (now - lastEmitMs < 120L) return
        lastEmitMs = now

        val rotMatrix = FloatArray(9)
        val orientation = FloatArray(3)
        SensorManager.getRotationMatrixFromVector(rotMatrix, event.values)
        SensorManager.getOrientation(rotMatrix, orientation)
        val azimuthDeg = ((Math.toDegrees(orientation[0].toDouble()) + 360.0) % 360.0)

        eventSink?.success(
            mapOf(
                "azimuthDeg" to azimuthDeg,
                "accuracy" to lastAccuracy,
                "available" to true
            )
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        lastAccuracy = accuracy
    }
}

class ContextStreamHandler(private val context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private var sensorManager: SensorManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private var proximityNear: Boolean = false
    private var lightLux: Double = 120.0
    private var motionEnergy: Double = 0.0
    private var hasLinearAcc: Boolean = false
    private val gravity = DoubleArray(3)
    private var lastEmitMs: Long = 0L
    private val mainHandler = Handler(Looper.getMainLooper())

    // Optional RAM-only ambient dB SPL sampler (only active when user has granted RECORD_AUDIO)
    @Volatile private var noiseLoopActive: Boolean = false
    @Volatile private var ambientDb: Double = -1.0 // -1 => mic permission not granted
    private var noiseThread: Thread? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val prox = sensorManager?.getDefaultSensor(Sensor.TYPE_PROXIMITY)
        val light = sensorManager?.getDefaultSensor(Sensor.TYPE_LIGHT)
        val linAcc = sensorManager?.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        val rawAcc = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (prox != null) sensorManager?.registerListener(this, prox, SensorManager.SENSOR_DELAY_UI)
        if (light != null) sensorManager?.registerListener(this, light, SensorManager.SENSOR_DELAY_NORMAL)
        if (linAcc != null) {
            hasLinearAcc = true
            sensorManager?.registerListener(this, linAcc, SensorManager.SENSOR_DELAY_NORMAL)
        } else if (rawAcc != null) {
            hasLinearAcc = false
            sensorManager?.registerListener(this, rawAcc, SensorManager.SENSOR_DELAY_NORMAL)
        }
        startAmbientNoiseLoop()
        emitSnapshot(force = true)
    }

    override fun onCancel(arguments: Any?) {
        noiseLoopActive = false
        noiseThread?.interrupt()
        noiseThread = null
        sensorManager?.unregisterListener(this)
        eventSink = null
    }

    private fun startAmbientNoiseLoop() {
        noiseLoopActive = true
        noiseThread = Thread {
            val sampleRate = 16000
            val frameSamples = 3200 // 200ms continuous RAM-only frame, ZERO audio saved!
            var rec: AudioRecord? = null
            var warmupSkipped = false

            fun releaseRec() {
                try {
                    rec?.stop()
                } catch (_: Throwable) {}
                try {
                    rec?.release()
                } catch (_: Throwable) {}
                rec = null
                warmupSkipped = false
            }

            try {
                while (noiseLoopActive) {
                    val hasMic = context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                        PackageManager.PERMISSION_GRANTED
                    if (!hasMic || SoundSenseService.isRunning) {
                        releaseRec()
                        if (!hasMic) ambientDb = -1.0
                        Thread.sleep(1000L)
                        continue
                    }

                    if (rec == null) {
                        val minBuf = AudioRecord.getMinBufferSize(
                            sampleRate,
                            AudioFormat.CHANNEL_IN_MONO,
                            AudioFormat.ENCODING_PCM_16BIT
                        ).coerceAtLeast(frameSamples * 4)

                        // Try VOICE_RECOGNITION (less AGC squashing) then fallback to MIC
                        val sources = intArrayOf(
                            MediaRecorder.AudioSource.VOICE_RECOGNITION,
                            MediaRecorder.AudioSource.MIC
                        )
                        for (src in sources) {
                            try {
                                val candidate = AudioRecord(
                                    src,
                                    sampleRate,
                                    AudioFormat.CHANNEL_IN_MONO,
                                    AudioFormat.ENCODING_PCM_16BIT,
                                    minBuf
                                )
                                if (candidate.state == AudioRecord.STATE_INITIALIZED) {
                                    candidate.startRecording()
                                    rec = candidate
                                    warmupSkipped = false
                                    break
                                } else {
                                    candidate.release()
                                }
                            } catch (_: Throwable) {}
                        }
                        if (rec == null) {
                            Thread.sleep(1500L)
                            continue
                        }
                    }

                    val pcm = ShortArray(frameSamples)
                    val read = rec?.read(pcm, 0, pcm.size) ?: 0
                    if (read <= 0) {
                        releaseRec()
                        Thread.sleep(500L)
                        continue
                    }
                    // Discard very first ADC warmup buffer after open
                    if (!warmupSkipped) {
                        warmupSkipped = true
                        continue
                    }

                    var sumSq = 0.0
                    var peakAbs = 0
                    for (i in 0 until read) {
                        val v = pcm[i].toInt()
                        val av = if (v < 0) -v else v
                        if (av > peakAbs) peakAbs = av
                        sumSq += v.toDouble() * v.toDouble()
                    }
                    val rms = sqrt(sumSq / read).coerceAtLeast(1.0)
                    // Calibrated mobile SPL estimate (quiet room ~38-46 dB, singing/shouting/traffic ~68-92 dB)
                    val rmsDb = 20.0 * log10(rms) + 12.0
                    val peakBoost = if (peakAbs > 4500) 6.0 else 0.0
                    val instDb = (rmsDb + peakBoost).coerceIn(30.0, 96.0)

                    // Fast attack (0.85) so shouting/clapping flips to Noisy immediately; gentle decay (0.25)
                    ambientDb = if (ambientDb < 0) {
                        instDb
                    } else if (instDb > ambientDb) {
                        ambientDb * 0.15 + instDb * 0.85
                    } else {
                        ambientDb * 0.75 + instDb * 0.25
                    }
                    mainHandler.post { emitSnapshot(force = true) }
                }
            } catch (_: InterruptedException) {
            } finally {
                releaseRec()
            }
        }.apply {
            isDaemon = true
            start()
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        var urgentEmit = false
        when (event.sensor.type) {
            Sensor.TYPE_PROXIMITY -> {
                val maxRange = event.sensor.maximumRange
                val nextNear = event.values[0] < maxRange.coerceAtMost(3.5f)
                if (nextNear != proximityNear) {
                    proximityNear = nextNear
                    urgentEmit = true
                }
            }
            Sensor.TYPE_LIGHT -> {
                lightLux = event.values[0].toDouble().coerceAtLeast(0.0)
            }
            Sensor.TYPE_LINEAR_ACCELERATION -> {
                val x = event.values[0].toDouble()
                val y = event.values[1].toDouble()
                val z = event.values[2].toDouble()
                val mag = sqrt(x * x + y * y + z * z)
                motionEnergy = motionEnergy * 0.65 + mag * 0.35
            }
            Sensor.TYPE_ACCELEROMETER -> {
                if (!hasLinearAcc) {
                    val alpha = 0.8
                    gravity[0] = alpha * gravity[0] + (1 - alpha) * event.values[0]
                    gravity[1] = alpha * gravity[1] + (1 - alpha) * event.values[1]
                    gravity[2] = alpha * gravity[2] + (1 - alpha) * event.values[2]
                    val lx = event.values[0] - gravity[0]
                    val ly = event.values[1] - gravity[1]
                    val lz = event.values[2] - gravity[2]
                    val mag = sqrt(lx * lx + ly * ly + lz * lz)
                    motionEnergy = motionEnergy * 0.65 + mag * 0.35
                }
            }
        }
        emitSnapshot(force = urgentEmit)
    }

    private fun emitSnapshot(force: Boolean) {
        val now = System.currentTimeMillis()
        if (!force && now - lastEmitMs < 400L) return
        lastEmitMs = now

        val db = ambientDb
        val dbText = if (db >= 0) " · ${db.toInt()} dB" else ""
        val detectedEnv: String
        val reason: String
        when {
            proximityNear && lightLux < 35.0 -> {
                detectedEnv = "pocket"
                reason = "Covered · ${lightLux.toInt()} lux$dbText"
            }
            proximityNear -> {
                detectedEnv = "pocket"
                reason = "Sensor covered$dbText"
            }
            db >= 65.0 -> {
                detectedEnv = "noisy"
                reason = "Loud audio · ${db.toInt()} dB"
            }
            motionEnergy >= 1.15 -> {
                detectedEnv = "walking"
                reason = "Moving · ${String.format("%.1f", motionEnergy)} m/s²$dbText"
            }
            lightLux >= 2500.0 && motionEnergy >= 0.45 -> {
                detectedEnv = "noisy"
                reason = "Outdoors · ${lightLux.toInt()} lux$dbText"
            }
            else -> {
                detectedEnv = "quiet"
                reason = "Still · ${lightLux.toInt()} lux$dbText"
            }
        }

        eventSink?.success(
            mapOf(
                "proximityNear" to proximityNear,
                "lightLux" to lightLux,
                "motionEnergy" to motionEnergy,
                "ambientDb" to db,
                "detectedEnv" to detectedEnv,
                "reason" to reason
            )
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
