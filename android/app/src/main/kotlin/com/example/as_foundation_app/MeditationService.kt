package com.example.as_foundation_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Shows a "Meditation is running" notification for as long as a session runs,
 * so the phone does not close the app when the member leaves it. The sound and
 * the clock stay in Flutter; this only keeps the app alive.
 */
class MeditationService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, "Meditation", NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        // Tapping the notification brings back the app that is already open
        // (not a new one from the start) and shows the meditation page.
        val open = PendingIntent.getActivity(
            this,
            ID,
            Intent(this, MainActivity::class.java)
                .setAction(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_LAUNCHER)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(OPEN_EXTRA, true),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = builder
            .setContentTitle("Meditation is running")
            .setContentText("Open the app and tap End session to stop.")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(open)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(ID, notification)
        }
        return START_NOT_STICKY
    }

    // Swiped away from the recent apps: the session is gone, so is this.
    override fun onTaskRemoved(rootIntent: Intent?) {
        stopSelf()
    }

    companion object {
        const val OPEN_EXTRA = "open_meditation"
        private const val CHANNEL = "meditation_running"
        private const val ID = 4712
    }
}
