package com.example.as_foundation_app

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.provider.ContactsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Gives the app the phone numbers saved on the phone, after the member allows it. */
class ContactsChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private var pending: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "asf/contacts").setMethodCallHandler { call, result ->
            if (call.method != "numbers") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            if (granted()) {
                read(result)
                return@setMethodCallHandler
            }
            if (pending != null) {
                result.error("busy", "Already asking for permission", null)
                return@setMethodCallHandler
            }
            pending = result
            activity.requestPermissions(arrayOf(Manifest.permission.READ_CONTACTS), REQUEST)
        }
    }

    private fun granted() =
        activity.checkSelfPermission(Manifest.permission.READ_CONTACTS) ==
            PackageManager.PERMISSION_GRANTED

    /** Returns true when the answer was for this channel. */
    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQUEST) return false
        val result = pending
        pending = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            if (result != null) read(result)
        } else {
            result?.error("denied", "Contacts permission was not given", null)
        }
        return true
    }

    private fun read(result: MethodChannel.Result) {
        Thread {
            try {
                val numbers = HashSet<String>()
                activity.contentResolver.query(
                    ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                    arrayOf(ContactsContract.CommonDataKinds.Phone.NUMBER),
                    null, null, null,
                )?.use {
                    while (it.moveToNext()) it.getString(0)?.let(numbers::add)
                }
                activity.runOnUiThread { result.success(numbers.toList()) }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error("read", "Could not read contacts", null) }
            }
        }.start()
    }

    companion object {
        private const val REQUEST = 4712
    }
}
