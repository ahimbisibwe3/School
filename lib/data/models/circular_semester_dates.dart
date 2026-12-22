import 'semester_calendar.dart';
import 'semester_end.dart';

/// The semester a circular made on [today] is for, from the Registrar's
/// calendar: this one, until it has ended, then the next one. Null when the
/// calendar has no usable pair of dates. Only a suggestion: every box it
/// fills stays editable.
({DateTime start, DateTime end})? circularSemesterDates(
  SemesterCalendar calendar,
  DateTime today,
) {
  final day = DateTime(today.year, today.month, today.day);
  final start = calendar.dateOf(CalendarDate.startsOn);
  final end = calendar.dateOf(CalendarDate.endsOn);
  final nextStart = calendar.dateOf(CalendarDate.nextStartsOn);
  final nextEnd = calendar.dateOf(CalendarDate.nextEndsOn);
  final thisEnded = end != null && day.isAfter(end);
  if (thisEnded && nextStart != null && nextEnd != null) {
    return (start: nextStart, end: nextEnd);
  }
  if (start != null && end != null && !thisEnded) {
    return (start: start, end: end);
  }
  return null;
}

/// YYYY-MM-DD, the way the circular keeps a date.
String circularDay(DateTime d) => SemesterEnd.format(d);

/// The first semester start that is not behind [today]: when students admitted
/// now begin and when classes report. Null when no such date is set.
DateTime? upcomingSemesterStart(SemesterCalendar calendar, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  for (final field in [CalendarDate.startsOn, CalendarDate.nextStartsOn]) {
    final start = calendar.dateOf(field);
    if (start != null && !day.isAfter(start)) return start;
  }
  return null;
}

/// The academic year a semester starting on [start] belongs to, written
/// "2026/27". The year starts in July or later; a start before that
/// (January to June) belongs to the year that began the July before.
String academicYearFor(DateTime start) {
  final first = start.month >= 7 ? start.year : start.year - 1;
  final second = ((first + 1) % 100).toString().padLeft(2, '0');
  return '$first/$second';
}

/// The label of the intake that begins on [start], like `JULY26` or
/// `JANUARY27`. Only a suggestion for a new intake; the Registrar may retype it.
String intakeLabelFor(DateTime start) {
  const months = [
    'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY',
    'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER',
  ];
  return '${months[start.month - 1]}${(start.year % 100).toString().padLeft(2, '0')}';
}
