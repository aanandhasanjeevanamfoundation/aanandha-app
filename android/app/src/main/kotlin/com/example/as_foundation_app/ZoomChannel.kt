package com.example.as_foundation_app

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Helpers for the live class on the web meeting page: ask for the camera and
 * microphone, and keep the screen on. (The Zoom Meeting SDK is not part of the
 * app any more; it made the app hundreds of MB bigger.)
 */
class ZoomChannel(private val activity: Activity, messenger: BinaryMessenger) {
    // The camera and microphone question that waits for an answer.
    private var asking: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "asf/zoom").setMethodCallHandler { call, result ->
            when (call.method) {
                "permissions" -> askPermissions(result)
                "keepScreenOn" -> {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.argument<Boolean>("on") == true) {
                        activity.window.addFlags(flag)
                    } else {
                        activity.window.clearFlags(flag)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun missing() = arrayOf(Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO)
        .filter { activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }

    private fun askPermissions(result: MethodChannel.Result) {
        val needed = missing()
        if (needed.isEmpty()) {
            result.success(true)
        } else if (asking != null) {
            result.error("busy", "Already asking for permission", null)
        } else {
            asking = result
            activity.requestPermissions(needed.toTypedArray(), REQUEST)
        }
    }

    /** Returns true when the answer was for this channel. */
    fun onPermissionResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST) return false
        asking?.success(missing().isEmpty())
        asking = null
        return true
    }

    companion object {
        private const val REQUEST = 4713
    }
}
