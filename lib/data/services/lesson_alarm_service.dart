import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/lesson_alarm_plan.dart';

/// Sets and clears this phone's own alarms for lessons, exams and activities.
/// Nothing is sent from a server: the phone plans them from the published
/// timetable and calendar, and reads them again when told they changed.
class LessonAlarmService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Android only for now; the app has no iOS build.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      // Its own category, so muting it in the phone's settings leaves school
      // notices on.
      'school_lessons',
      'Lesson reminders',
      channelDescription: 'Lessons, exams and activities',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<bool> _init() async {
    if (!isSupported) return false;
    if (_ready) return true;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
    return true;
  }

  /// Asks Android for permission to show notifications (Android 13 and up).
  /// True when alarms can show.
  static Future<bool> askPermission() async {
    try {
      if (!await _init()) return false;
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Replaces every alarm this app had set with [alarms]. The times are
  /// inexact on purpose: exact alarms need a permission Google Play restricts,
  /// and a reminder a few minutes late is fine.
  static Future<void> replaceAll(List<PlannedAlarm> alarms) async {
    try {
      if (!await _init()) return;
      await _plugin.cancelAll();
      for (final a in alarms) {
        await _plugin.zonedSchedule(
          a.id,
          a.title,
          a.body,
          tz.TZDateTime.from(a.at, tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {
      // Alarms are extra; the timetable itself still works.
    }
  }

  /// Clears them all, e.g. on sign-out, so a borrowed phone keeps none.
  static Future<void> cancelAll() => replaceAll(const []);
}
