package com.example.as_foundation_app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * The phone's step sensors, for the walking routine. The step counter gives the
 * total since the phone started; the step detector tells that a step is being
 * taken right now. Both need the "physical activity" permission.
 */
class StepChannel(private val activity: Activity, messenger: BinaryMessenger) :
    SensorEventListener {
    private val sensors =
        activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null

    // The permission question that waits for an answer.
    private var asking: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "asf/steps").setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(
                    sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null,
                )
                "allowed" -> result.success(allowed())
                "ask" -> ask(result)
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, "asf/steps/events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    sink = events
                    register()
                }

                override fun onCancel(arguments: Any?) {
                    stop()
                    sink = null
                }
            },
        )
    }

    private fun allowed() = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
        activity.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) ==
        PackageManager.PERMISSION_GRANTED

    private fun ask(result: MethodChannel.Result) {
        if (allowed()) {
            result.success(true)
        } else if (asking != null) {
            result.error("busy", "Already asking for permission", null)
        } else {
            asking = result
            activity.requestPermissions(
                arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                REQUEST,
            )
        }
    }

    /** Returns true when the answer was for this channel. */
    fun onPermissionResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST) return false
        asking?.success(allowed())
        asking = null
        return true
    }

    private fun register() {
        stop()
        for (type in intArrayOf(Sensor.TYPE_STEP_COUNTER, Sensor.TYPE_STEP_DETECTOR)) {
            sensors.getDefaultSensor(type)?.let {
                sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_FASTEST)
            }
        }
    }

    fun stop() = sensors.unregisterListener(this)

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_STEP_COUNTER) {
            sink?.success(mapOf("total" to event.values[0].toLong()))
        } else {
            sink?.success(mapOf("step" to true))
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    companion object {
        private const val REQUEST = 4714
    }
}
