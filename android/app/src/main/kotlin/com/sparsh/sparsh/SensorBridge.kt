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
    private var lightLux: Double = 100.0
    private var motionEnergy: Double = 0.0
    private var lastEmitMs: Long = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val prox = sensorManager?.getDefaultSensor(Sensor.TYPE_PROXIMITY)
        val light = sensorManager?.getDefaultSensor(Sensor.TYPE_LIGHT)
        val linAcc = sensorManager?.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        if (prox != null) sensorManager?.registerListener(this, prox, SensorManager.SENSOR_DELAY_NORMAL)
        if (light != null) sensorManager?.registerListener(this, light, SensorManager.SENSOR_DELAY_NORMAL)
        if (linAcc != null) sensorManager?.registerListener(this, linAcc, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onCancel(arguments: Any?) {
        sensorManager?.unregisterListener(this)
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        when (event.sensor.type) {
            Sensor.TYPE_PROXIMITY -> {
                val maxRange = event.sensor.maximumRange
                proximityNear = event.values[0] < maxRange.coerceAtMost(3.0f)
            }
            Sensor.TYPE_LIGHT -> {
                lightLux = event.values[0].toDouble()
            }
            Sensor.TYPE_LINEAR_ACCELERATION -> {
                val x = event.values[0].toDouble()
                val y = event.values[1].toDouble()
                val z = event.values[2].toDouble()
                val mag = sqrt(x * x + y * y + z * z)
                motionEnergy = motionEnergy * 0.7 + mag * 0.3
            }
        }
        val now = System.currentTimeMillis()
        if (now - lastEmitMs >= 500L) {
            lastEmitMs = now
            eventSink?.success(
                mapOf(
                    "proximityNear" to proximityNear,
                    "lightLux" to lightLux,
                    "motionEnergy" to motionEnergy
                )
            )
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
