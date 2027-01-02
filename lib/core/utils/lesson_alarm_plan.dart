import '../../data/models/calendar_event.dart';
import '../../data/models/reminder_settings.dart';
import 'next_lesson.dart';

/// One alarm the phone will set for itself.
class PlannedAlarm {
  final int id;
  final DateTime at;
  final String title;
  final String body;

  const PlannedAlarm({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });
}

/// The day an all-day exam or activity is announced, at this hour.
const allDayAlarmHour = 7;

/// At most this many alarms are kept: the soonest ones. Android holds a few
/// hundred per app; the rest are planned again when the app is next opened.
const maxAlarms = 60;

String _hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

String _early(int minutes) => minutes >= 60 && minutes % 60 == 0
    ? '${minutes ~/ 60} h'
    : '$minutes min';

/// True when a holiday that concerns this person covers [day].
bool isHoliday(List<CalendarEvent> events, DateTime day,
        {required bool student}) =>
    events.any((e) =>
        e.kind == CalendarEventKind.holiday &&
        e.concerns(student: student) &&
        e.coversDay(day));

/// The alarms for the next [days] days, soonest first, from the published
/// timetable and the dated events. No lesson alarm on a holiday. Only what is
/// switched on in [settings] is planned. [student] is true for a student or a
/// parent, false for a tutor; [showClass] adds the class to a lesson.
List<PlannedAlarm> planAlarms({
  required List<Lesson> lessons,
  required List<CalendarEvent> events,
  required ReminderSettings settings,
  required DateTime now,
  required bool student,
  bool showClass = false,
  int days = 7,
}) {
  final lead = Duration(minutes: settings.leadMinutes);
  final found = <({DateTime at, String title, String body})>[];
  final today = DateTime(now.year, now.month, now.day);

  for (var ahead = 0; ahead < days; ahead++) {
    final day = DateTime(today.year, today.month, today.day + ahead);
    final off = isHoliday(events, day, student: student);

    if (settings.lessons && !off) {
      for (final l in lessons) {
        if (l.weekday != day.weekday) continue;
        final starts = day.add(Duration(minutes: l.start));
        final at = starts.subtract(lead);
        if (!at.isAfter(now)) continue;
        found.add((
          at: at,
          title: '${l.name} at ${_hhmm(l.start)}',
          body: [
            'Starts in ${_early(settings.leadMinutes)}',
            if (showClass && l.className.isNotEmpty) l.className,
          ].join(' · '),
        ));
      }
    }

    for (final e in events) {
      if (e.kind == CalendarEventKind.holiday ||
          !e.concerns(student: student) ||
          !e.coversDay(day)) {
        continue;
      }
      final on = e.kind == CalendarEventKind.exam
          ? settings.exams
          : settings.activities;
      if (!on) continue;
      final start = e.start;
      final DateTime at;
      final String body;
      if (start == null) {
        at = day.add(const Duration(hours: allDayAlarmHour));
        body = '${e.kind.label} today';
      } else {
        at = day.add(Duration(minutes: start)).subtract(lead);
        body = '${e.kind.label} at ${_hhmm(start)}, in '
            '${_early(settings.leadMinutes)}';
      }
      if (!at.isAfter(now)) continue;
      found.add((at: at, title: e.title, body: body));
    }
  }

  found.sort((a, b) => a.at.compareTo(b.at));
  return [
    for (var i = 0; i < found.length && i < maxAlarms; i++)
      PlannedAlarm(
        id: i + 1,
        at: found[i].at,
        title: found[i].title,
        body: found[i].body,
      ),
  ];
}
