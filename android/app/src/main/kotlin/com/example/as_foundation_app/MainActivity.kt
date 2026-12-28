package com.example.as_foundation_app

import android.content.ContentValues
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    // True when the song is for a meditation session (copied into the app),
    // false when it is for the alarm (copied into the Alarms folder).
    private var pendingSession = false
    private var speech: SpeechChannel? = null
    private var contacts: ContactsChannel? = null
    private var zoom: ZoomChannel? = null
    private var steps: StepChannel? = null
    private var meditation: MethodChannel? = null
    private var preview: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        speech = SpeechChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        contacts = ContactsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        zoom = ZoomChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        steps = StepChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // Keeps the app alive while a meditation session runs.
        meditation = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "asf/meditation")
        meditation?.setMethodCallHandler { call, result ->
                val service = Intent(this, MeditationService::class.java)
                try {
                    when (call.method) {
                        "start" ->
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(service)
                            } else {
                                startService(service)
                            }
                        "stop" -> stopService(service)
                        else -> return@setMethodCallHandler result.notImplemented()
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.success(false)
                }
            }
        // Opens the phone's own settings pages that decide whether
        // notifications really arrive.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "asf/system")
            .setMethodCallHandler { call, result ->
                val intent = when (call.method) {
                    "notificationSettings" ->
                        Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName)
                    "batterySettings" ->
                        Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                    "appSettings" ->
                        Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                            .setData(Uri.parse("package:$packageName"))
                    else -> null
                }
                if (intent == null) {
                    result.notImplemented()
                } else {
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        // Some phones have no such page: fall back to the app page.
                        try {
                            startActivity(
                                Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                    .setData(Uri.parse("package:$packageName"))
                            )
                            result.success(true)
                        } catch (e2: Exception) {
                            result.success(false)
                        }
                    }
                }
            }
        // Lets the member pick a song from the phone to use as the alarm sound.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "asf/alarm_sound")
            .setMethodCallHandler { call, result ->
                // Plays a sound once, so it can be heard before it is chosen.
                if (call.method == "preview") {
                    result.success(
                        playPreview(call.argument<String>("kind"), call.argument<String>("value"))
                    )
                    return@setMethodCallHandler
                }
                if (call.method == "stopPreview") {
                    stopPreview()
                    result.success(true)
                    return@setMethodCallHandler
                }
                if (call.method != "pick" && call.method != "pickSession") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (pending != null) {
                    result.error("busy", "Already choosing a sound", null)
                    return@setMethodCallHandler
                }
                pending = result
                pendingSession = call.method == "pickSession"
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "audio/*"
                }
                startActivityForResult(intent, PICK_SOUND)
            }
    }

    private fun playPreview(kind: String?, value: String?): Boolean {
        stopPreview()
        return try {
            val uri = Uri.parse(
                if (kind == "app") "android.resource://$packageName/raw/$value" else value
            )
            preview = MediaPlayer().apply {
                // The alarm volume, the same one the alarm will ring with.
                setAudioAttributes(
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build()
                )
                setDataSource(this@MainActivity, uri)
                prepare()
                start()
            }
            true
        } catch (e: Exception) {
            stopPreview()
            false
        }
    }

    private fun stopPreview() {
        preview?.release()
        preview = null
    }

    override fun onPause() {
        stopPreview()
        super.onPause()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray,
    ) {
        if (contacts?.onPermissionResult(requestCode, grantResults) == true) return
        if (zoom?.onPermissionResult(requestCode) == true) return
        if (steps?.onPermissionResult(requestCode) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    // The "Meditation is running" notification was tapped.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra(MeditationService.OPEN_EXTRA, false)) {
            meditation?.invokeMethod("open", null)
        }
    }

    override fun onDestroy() {
        // The session lives in this screen: without it, drop the notification.
        if (isFinishing) stopService(Intent(this, MeditationService::class.java))
        speech?.shutdown()
        steps?.stop()
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_SOUND) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending
        pending = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result?.success(null) // cancelled
            return
        }
        val forSession = pendingSession
        Thread {
            val chosen = try {
                if (forSession) importForSession(uri) else importAsAlarmSound(uri)
            } catch (e: Exception) {
                null
            }
            runOnUiThread {
                if (chosen != null) result?.success(chosen)
                else result?.error("import", "Could not use that file", null)
            }
        }.start()
    }

    /**
     * Copies the chosen song into the app's own storage, so the meditation
     * session can play it from a normal file path.
     */
    private fun importForSession(source: Uri): Map<String, String>? {
        var name = "My song"
        contentResolver.query(source, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) name = it.getString(0) ?: name
        }
        val dest = java.io.File(filesDir, "session_song")
        contentResolver.openInputStream(source)?.use { input ->
            dest.outputStream().use { output -> input.copyTo(output) }
        } ?: return null
        return mapOf("path" to dest.absolutePath, "name" to name)
    }

    /**
     * Copies the chosen song into the phone's Alarms folder. The system can
     * play a file there at alarm time even when the app is closed, and no
     * storage permission is needed for it.
     */
    private fun importAsAlarmSound(source: Uri): Map<String, String>? {
        val resolver = contentResolver
        var name = "Alarm sound"
        resolver.query(source, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) name = it.getString(0) ?: name
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            // Older phones: use the picked file directly.
            return mapOf("uri" to source.toString(), "name" to name)
        }
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, "ASF_$name")
            put(MediaStore.Audio.Media.MIME_TYPE, resolver.getType(source) ?: "audio/mpeg")
            put(MediaStore.Audio.Media.IS_ALARM, 1)
            put(
                MediaStore.Audio.Media.RELATIVE_PATH,
                Environment.DIRECTORY_ALARMS + "/Aanandha Sanjeevanam"
            )
            put(MediaStore.Audio.Media.IS_PENDING, 1)
        }
        val dest = resolver.insert(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values)
            ?: return null
        resolver.openInputStream(source)?.use { input ->
            resolver.openOutputStream(dest)?.use { output -> input.copyTo(output) }
        } ?: return null
        values.clear()
        values.put(MediaStore.Audio.Media.IS_PENDING, 0)
        resolver.update(dest, values, null, null)
        return mapOf("uri" to dest.toString(), "name" to name)
    }

    companion object {
        private const val PICK_SOUND = 4711
    }
}
