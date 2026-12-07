package com.sparsh.sparsh

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel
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
        emitSnapshot(force = true)
    }

    override fun onCancel(arguments: Any?) {
        sensorManager?.unregisterListener(this)
        eventSink = null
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

        val detectedEnv: String
        val reason: String
        when {
            proximityNear && lightLux < 35.0 -> {
                detectedEnv = "pocket"
                reason = "Covered · ${lightLux.toInt()} lux"
            }
            proximityNear -> {
                detectedEnv = "pocket"
                reason = "Sensor covered"
            }
            motionEnergy >= 1.15 -> {
                detectedEnv = "walking"
                reason = "Moving · ${String.format("%.1f", motionEnergy)} m/s²"
            }
            lightLux >= 2500.0 && motionEnergy >= 0.45 -> {
                detectedEnv = "noisy"
                reason = "Outdoors · ${lightLux.toInt()} lux"
            }
            else -> {
                detectedEnv = "quiet"
                reason = "Still · ${lightLux.toInt()} lux"
            }
        }

        eventSink?.success(
            mapOf(
                "proximityNear" to proximityNear,
                "lightLux" to lightLux,
                "motionEnergy" to motionEnergy,
                "detectedEnv" to detectedEnv,
                "reason" to reason
            )
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
