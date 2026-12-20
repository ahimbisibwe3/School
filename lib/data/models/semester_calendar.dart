import 'semester_end.dart';

/// The four dates of the Registrar's semester calendar (`settings/semester`).
/// Names match the stored fields.
enum CalendarDate {
  startsOn('This semester starts'),
  endsOn('This semester ends'),
  nextStartsOn('Next semester starts'),
  nextEndsOn('Next semester ends');

  final String label;
  const CalendarDate(this.label);
}

/// This semester's and the next semester's dates, all tracks together. When the
/// next one starts, the Worker moves every Active student up one semester and
/// the next dates become this semester's. Dates are YYYY-MM-DD; one that is
/// missing or not a real date reads as unset.
class SemesterCalendar {
  final String? startsOn;
  final String? endsOn;
  final String? nextStartsOn;
  final String? nextEndsOn;

  const SemesterCalendar({
    this.startsOn,
    this.endsOn,
    this.nextStartsOn,
    this.nextEndsOn,
  });

  factory SemesterCalendar.fromMap(Map<String, dynamic>? data) =>
      SemesterCalendar(
        startsOn: _day(data?['startsOn']),
        endsOn: _day(data?['endsOn']),
        nextStartsOn: _day(data?['nextStartsOn']),
        nextEndsOn: _day(data?['nextEndsOn']),
      );

  static String? _day(Object? value) =>
      value is String && SemesterEnd.parse(value) != null ? value : null;

  String? valueOf(CalendarDate date) => switch (date) {
        CalendarDate.startsOn => startsOn,
        CalendarDate.endsOn => endsOn,
        CalendarDate.nextStartsOn => nextStartsOn,
        CalendarDate.nextEndsOn => nextEndsOn,
      };

  DateTime? dateOf(CalendarDate date) => SemesterEnd.parse(valueOf(date));

  /// Both dates of the next semester are set, so the Worker can move students
  /// up and carry the calendar on.
  bool get nextIsSet => nextStartsOn != null && nextEndsOn != null;

  /// What is wrong with moving [field] to [picked], or null when it is fine.
  /// [today] is a date only. The next semester must start after today (students
  /// move up on that day) and after this one ends.
  String? check(CalendarDate field, DateTime picked, DateTime today) {
    final start = dateOf(CalendarDate.startsOn);
    final end = dateOf(CalendarDate.endsOn);
    final nextStart = dateOf(CalendarDate.nextStartsOn);
    final nextEnd = dateOf(CalendarDate.nextEndsOn);
    switch (field) {
      case CalendarDate.startsOn:
        if (end != null && !picked.isBefore(end)) {
          return 'The start must be before the end (${endsOn!}).';
        }
      case CalendarDate.endsOn:
        if (start != null && !picked.isAfter(start)) {
          return 'The end must be after the start (${startsOn!}).';
        }
      case CalendarDate.nextStartsOn:
        if (!picked.isAfter(today)) {
          return 'Choose a day after today. Students move up on this day.';
        }
        if (end != null && !picked.isAfter(end)) {
          return 'The next semester must start after this one ends '
              '(${endsOn!}).';
        }
        if (nextEnd != null && !picked.isBefore(nextEnd)) {
          return 'The start must be before the end (${nextEndsOn!}).';
        }
      case CalendarDate.nextEndsOn:
        if (nextStart != null && !picked.isAfter(nextStart)) {
          return 'The end must be after the start (${nextStartsOn!}).';
        }
    }
    return null;
  }
}
