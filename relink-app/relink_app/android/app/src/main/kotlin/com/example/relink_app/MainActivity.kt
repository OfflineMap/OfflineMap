package com.example.relink_app

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity(), EventChannel.StreamHandler, SensorEventListener {
    private var eventSink: EventChannel.EventSink? = null
    private lateinit var sensorManager: SensorManager
    private var rotationVectorSensor: Sensor? = null
    private var accelerometerSensor: Sensor? = null
    private var magneticFieldSensor: Sensor? = null
    private val accelerometerReading = FloatArray(3)
    private val magnetometerReading = FloatArray(3)
    private var hasAccelerometerReading = false
    private var hasMagnetometerReading = false
    private var lastHeading = Double.NaN
    private var lastEmittedAtMillis = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        rotationVectorSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        accelerometerSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        magneticFieldSensor = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "relink/compass_heading"
        ).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        startHeadingSensors()
    }

    override fun onCancel(arguments: Any?) {
        stopHeadingSensors()
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> emitRotationVectorHeading(event.values)
            Sensor.TYPE_ACCELEROMETER -> {
                System.arraycopy(event.values, 0, accelerometerReading, 0, accelerometerReading.size)
                hasAccelerometerReading = true
                emitFallbackHeadingIfReady()
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                System.arraycopy(event.values, 0, magnetometerReading, 0, magnetometerReading.size)
                hasMagnetometerReading = true
                emitFallbackHeadingIfReady()
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun startHeadingSensors() {
        lastHeading = Double.NaN
        lastEmittedAtMillis = 0L
        rotationVectorSensor?.let {
            sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
            return
        }
        accelerometerSensor?.let {
            sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
        magneticFieldSensor?.let {
            sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
    }

    private fun stopHeadingSensors() {
        sensorManager.unregisterListener(this)
        hasAccelerometerReading = false
        hasMagnetometerReading = false
    }

    private fun emitRotationVectorHeading(values: FloatArray) {
        val rotationMatrix = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(rotationMatrix, values)
        emitHeadingFromRotationMatrix(rotationMatrix)
    }

    private fun emitFallbackHeadingIfReady() {
        if (!hasAccelerometerReading || !hasMagnetometerReading) {
            return
        }
        val rotationMatrix = FloatArray(9)
        val inclinationMatrix = FloatArray(9)
        val hasRotationMatrix = SensorManager.getRotationMatrix(
            rotationMatrix,
            inclinationMatrix,
            accelerometerReading,
            magnetometerReading
        )
        if (hasRotationMatrix) {
            emitHeadingFromRotationMatrix(rotationMatrix)
        }
    }

    private fun emitHeadingFromRotationMatrix(rotationMatrix: FloatArray) {
        val orientation = FloatArray(3)
        SensorManager.getOrientation(rotationMatrix, orientation)
        val heading = ((Math.toDegrees(orientation[0].toDouble()) + 360.0) % 360.0)
        emitHeading(heading)
    }

    private fun emitHeading(heading: Double) {
        val now = System.currentTimeMillis()
        val changedEnough = lastHeading.isNaN() || kotlin.math.abs(heading - lastHeading) >= 1.0
        val waitedEnough = now - lastEmittedAtMillis >= 100
        if (changedEnough && waitedEnough) {
            lastHeading = heading
            lastEmittedAtMillis = now
            eventSink?.success(heading)
        }
    }
}
