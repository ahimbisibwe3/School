package com.schools.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FragmentActivity, because the fingerprint prompt needs one.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createAlertChannel()
    }

    /// Lets the app tell a phone restart from a long wait: the boot count
    /// changes on every restart, and the elapsed time (which keeps counting
    /// while the phone sleeps) starts again from zero.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "school/session")
            .setMethodCallHandler { call, result ->
                if (call.method == "clock") {
                    val boots = Settings.Global.getInt(contentResolver, "boot_count", -1)
                    result.success(
                        mapOf(
                            "boot" to boots,
                            "elapsed" to SystemClock.elapsedRealtime(),
                        ),
                    )
                } else {
                    result.notImplemented()
                }
            }
    }

    /// High importance, so push notifications show as a banner with sound.
    /// The id must match the Worker (worker/src/fcm.js) and the manifest.
    private fun createAlertChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "school_alerts",
            "CONFIGSCH alerts",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Messages and notices from CONFIGSCH"
        }
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }
}
