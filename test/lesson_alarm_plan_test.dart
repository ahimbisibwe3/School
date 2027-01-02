import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/lesson_alarm_plan.dart';
import 'package:school_app/core/utils/next_lesson.dart';
import 'package:school_app/data/models/calendar_event.dart';
import 'package:school_app/data/models/reminder_settings.dart';
import 'package:school_app/data/models/timetable_enums.dart';

void main() {
  // Monday 4 January 2027, 06:00.
  final now = DateTime(2027, 1, 4, 6);
  const monday8 = Lesson(
    weekday: 1,
    start: 8 * 60,
    subjectId: 's1',
    name: 'Anatomy',
    className: 'Nursing Y1 S1',
  );

  CalendarEvent event(
    CalendarEventKind kind,
    DateTime date, {
    DateTime? end,
    int? start,
    TimetableAudience audience = TimetableAudience.everyone,
  }) =>
      CalendarEvent(
        id: 'e',
        kind: kind,
        title: 'Thing',
        date: date,
        endDate: end ?? date,
        start: start,
        audience: audience,
      );

  List<PlannedAlarm> plan(
    List<Lesson> lessons,
    List<CalendarEvent> events, {
    ReminderSettings settings = const ReminderSettings(),
    bool student = true,
  }) =>
      planAlarms(
        lessons: lessons,
        events: events,
        settings: settings,
        now: now,
        student: student,
      );

  test('a lesson is announced the chosen time before it starts', () {
    final alarms = plan([monday8], const []);
    expect(alarms.first.at, DateTime(2027, 1, 4, 7, 45));
    expect(alarms.first.title, 'Anatomy at 08:00');
    expect(alarms.first.body, 'Starts in 15 min');
    // Next Monday is outside the seven days planned ahead.
    expect(alarms.length, 1);
    final early = plan([monday8], const [],
        settings: const ReminderSettings(leadMinutes: 60));
    expect(early.first.at, DateTime(2027, 1, 4, 7));
  });

  test('a lesson whose alarm time has passed is not set', () {
    final late = planAlarms(
      lessons: const [monday8],
      events: const [],
      settings: const ReminderSettings(),
      now: DateTime(2027, 1, 4, 7, 50),
      student: true,
    );
    expect(late, isEmpty);
  });

  test('a holiday has no lesson alarms, and the next week is not affected', () {
    final holiday = event(CalendarEventKind.holiday, DateTime(2027, 1, 4));
    final alarms = plan([monday8], [holiday]);
    expect(alarms, isEmpty);
    expect(isHoliday([holiday], DateTime(2027, 1, 4), student: true), isTrue);
    expect(isHoliday([holiday], DateTime(2027, 1, 5), student: true), isFalse);
  });

  test('a staff-only holiday does not stop a student\'s lessons', () {
    final staffOff = event(
      CalendarEventKind.holiday,
      DateTime(2027, 1, 4),
      audience: TimetableAudience.staff,
    );
    expect(plan([monday8], [staffOff]), hasLength(1));
    expect(plan([monday8], [staffOff], student: false), isEmpty);
  });

  test('each switch turns off its own kind only', () {
    final exam = event(CalendarEventKind.exam, DateTime(2027, 1, 5), start: 540);
    final activity =
        event(CalendarEventKind.activity, DateTime(2027, 1, 6), start: 600);
    const off = ReminderSettings(lessons: false, exams: false);
    final alarms = plan([monday8], [exam, activity], settings: off);
    expect(alarms, hasLength(1));
    expect(alarms.single.at, DateTime(2027, 1, 6, 9, 45));
    expect(
      plan([monday8], [exam, activity],
          settings: const ReminderSettings(
              lessons: false, exams: false, activities: false)),
      isEmpty,
    );
  });

  test('an all-day entry is announced at 7 in the morning, each day', () {
    final camp = event(
      CalendarEventKind.activity,
      DateTime(2027, 1, 5),
      end: DateTime(2027, 1, 6),
    );
    final alarms = plan(const [], [camp]);
    expect(alarms.map((a) => a.at), [
      DateTime(2027, 1, 5, 7),
      DateTime(2027, 1, 6, 7),
    ]);
    expect(alarms.first.body, 'Activity today');
  });

  test('a student is not told of a staff-only exam', () {
    final staffExam = event(
      CalendarEventKind.exam,
      DateTime(2027, 1, 5),
      start: 540,
      audience: TimetableAudience.staff,
    );
    expect(plan(const [], [staffExam]), isEmpty);
    expect(plan(const [], [staffExam], student: false), hasLength(1));
  });

  test('alarms are soonest first, numbered, and capped', () {
    final every = [
      for (var d = 1; d <= 7; d++)
        Lesson(weekday: d, start: 9 * 60, subjectId: 's$d', name: 'L$d'),
      for (var d = 1; d <= 7; d++)
        Lesson(weekday: d, start: 10 * 60, subjectId: 't$d', name: 'M$d'),
    ];
    final alarms = plan(every, const []);
    expect(alarms, hasLength(14));
    expect(alarms.map((a) => a.id), [for (var i = 1; i <= 14; i++) i]);
    expect(alarms.map((a) => a.at).toList(),
        (alarms.map((a) => a.at).toList()..sort()));
    final many = planAlarms(
      lessons: every,
      events: const [],
      settings: const ReminderSettings(),
      now: now,
      student: true,
      days: 60,
    );
    expect(many, hasLength(maxAlarms));
  });

  test('Next up skips a holiday', () {
    const wednesday8 = Lesson(
      weekday: 3,
      start: 8 * 60,
      subjectId: 's2',
      name: 'Physiology',
    );
    final next = nextLesson(
      [monday8, wednesday8],
      DateTime(2027, 1, 3, 12),
      skipDay: (day) => day == DateTime(2027, 1, 4),
    );
    expect(next?.lesson.name, 'Physiology');
    expect(next?.day, DateTime(2027, 1, 6));
  });

  test('an event is read from its stored fields, and refused when broken', () {
    final e = CalendarEvent.fromMap('x', {
      'kind': 'exam',
      'title': 'Paper',
      'date': '2027-03-01',
      'endDate': '2027-03-02',
      'start': 540,
      'audience': 'students',
    });
    expect(e?.start, 540);
    expect(e?.coversDay(DateTime(2027, 3, 2, 15)), isTrue);
    expect(e?.toMap()['endDate'], '2027-03-02');
    expect(
      CalendarEvent.fromMap('y', {
        'kind': 'exam',
        'title': 'Paper',
        'date': '2027-03-02',
        'endDate': '2027-03-01',
        'audience': 'students',
      }),
      isNull,
    );
  });
}
