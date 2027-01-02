import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/lesson_alarm_plan.dart';
import '../../core/utils/next_lesson.dart';
import '../models/calendar_event.dart';
import '../models/reminder_settings.dart';
import '../repositories/calendar_event_repository.dart';
import 'lesson_alarm_service.dart';

/// Plans this phone's alarms again from the lessons and events it has just
/// read. Runs whenever the welcome screen loads and whenever the settings
/// change, so a moved lesson or a new holiday reaches the phone on its next
/// opening.
class ReminderSync {
  /// Bumped by the settings dialog; the welcome screen plans again.
  static final ValueNotifier<int> refresh = ValueNotifier<int>(0);

  /// Dated events from today on; empty when they cannot be read.
  static Future<List<CalendarEvent>> events() async {
    try {
      return await CalendarEventRepository()
          .fetchFrom(DateTime.now())
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return const [];
    }
  }

  /// Sets the alarms for [lessons] and [events], or clears them all when
  /// everything is switched off. [student] is true for a student or parent.
  static Future<void> apply({
    required List<Lesson> lessons,
    required List<CalendarEvent> events,
    required bool student,
  }) async {
    final settings = await ReminderSettings.load();
    if (!settings.anyOn) {
      await LessonAlarmService.cancelAll();
      return;
    }
    final alarms = planAlarms(
      lessons: lessons,
      events: events,
      settings: settings,
      now: DateTime.now(),
      student: student,
      showClass: !student,
    );
    if (alarms.isNotEmpty) await _askOnce();
    await LessonAlarmService.replaceAll(alarms);
  }

  static const _askedKey = 'reminders_permission_asked';

  /// Android's notification question is put once, when there is a first alarm
  /// to show. After that only the Reminders settings ask again, so the person
  /// is not nagged each time the app opens.
  static Future<void> _askOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_askedKey) ?? false) return;
      await prefs.setBool(_askedKey, true);
      await LessonAlarmService.askPermission();
    } catch (_) {
      // The alarms are still set; they just may not show.
    }
  }
}
