package com.example.walkmate

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        // Create notification channels BEFORE super.onCreate()
        // so flutter_background_service can find them when it calls
        // startForeground() during engine initialization on MIUI/Redmi.
        createNotificationChannels()
        super.onCreate(savedInstanceState)
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val manager = getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager

        // ── Channel 1: background tracking (silent, ongoing) ─────────────────
        val trackingChannel = NotificationChannel(
            "walkmate_tracking",
            "WalkMate Tracking",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Shows WalkMate tracking progress"
            setSound(null, null)
            enableVibration(false)
            enableLights(false)
            setShowBadge(false)
        }

        // ── Channel 2: general notifications (reminders, achievements) ────────
        val mainChannel = NotificationChannel(
            "walkmate_main",
            "WalkMate",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "WalkMate notifications for reminders and achievements"
            enableVibration(true)
            setShowBadge(true)
        }

        manager.createNotificationChannel(trackingChannel)
        manager.createNotificationChannel(mainChannel)
    }
}