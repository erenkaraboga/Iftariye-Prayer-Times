package com.erenkaraboga.prayer7

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "iftariye/compass")
            .setStreamHandler(CompassStream(this))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "iftariye/surfaces")
            .setMethodCallHandler { _, result ->
                Schedule.refresh(applicationContext)
                DhikrWidgetProvider.updateAll(applicationContext)
                result.success(null)
            }
    }
}

/** Gerçek kuzeye göre derece cinsinden yön yayınlar (0-360). */
private class CompassStream(private val activity: MainActivity) :
    EventChannel.StreamHandler, SensorEventListener {

    private val sensors = activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null) {
            events.error("no_sensor", "Bu cihazda pusula yok", null)
            return
        }
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toFloat() ?: 39f
        val lon = (args?.get("lon") as? Number)?.toFloat() ?: 35f
        declination = GeomagneticField(lat, lon, 0f, System.currentTimeMillis()).declination
        sink = events
        sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val raw = FloatArray(9)
        val matrix = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(raw, event.values)
        @Suppress("DEPRECATION")
        val (x, y) = when (activity.windowManager.defaultDisplay.rotation) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_180 -> SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        SensorManager.remapCoordinateSystem(raw, x, y, matrix)
        val orientation = SensorManager.getOrientation(matrix, FloatArray(3))
        val heading = Math.toDegrees(orientation[0].toDouble()) + declination
        sink?.success((heading + 360) % 360)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}
