package com.schools.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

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
        // A person's reminder, handed to the phone's own Clock or Calendar.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "school/reminder")
            .setMethodCallHandler { call, result ->
                val title = call.argument<String>("title") ?: ""
                val at = call.argument<Long>("at")
                val intent = when {
                    at == null -> null
                    call.method == "alarm" -> {
                        val time = Calendar.getInstance().apply { timeInMillis = at }
                        Intent(AlarmClock.ACTION_SET_ALARM)
                            .putExtra(AlarmClock.EXTRA_HOUR, time.get(Calendar.HOUR_OF_DAY))
                            .putExtra(AlarmClock.EXTRA_MINUTES, time.get(Calendar.MINUTE))
                            .putExtra(AlarmClock.EXTRA_MESSAGE, title)
                    }
                    call.method == "calendar" ->
                        Intent(Intent.ACTION_INSERT, CalendarContract.Events.CONTENT_URI)
                            .putExtra(CalendarContract.Events.TITLE, title)
                            .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, at)
                            .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, at + 30 * 60 * 1000)
                    else -> null
                }
                if (intent == null) {
                    result.notImplemented()
                } else {
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    } catch (e: SecurityException) {
                        result.success(false)
                    }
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
