import 'semester_end.dart';
import 'timetable_enums.dart';

/// What a dated entry of the school calendar is. [value] is stored; it must
/// match the rules.
enum CalendarEventKind {
  exam('exam', 'Exam'),
  activity('activity', 'Activity'),
  holiday('holiday', 'Holiday');

  final String value;
  final String label;
  const CalendarEventKind(this.value, this.label);

  static CalendarEventKind? fromValue(Object? value) {
    for (final k in values) {
      if (k.value == value) return k;
    }
    return null;
  }
}

/// An exam, an activity or a holiday on real dates, so phones can remind
/// people and skip lessons on holidays. Timetable grids are free text and
/// cannot do this. It covers [date] to [endDate] (both included); with a
/// [start] time it is a timed event, otherwise it lasts the day.
class CalendarEvent {
  final String id;
  final CalendarEventKind kind;
  final String title;
  final DateTime date;
  final DateTime endDate;

  /// Minutes after midnight, or null for an all-day event.
  final int? start;
  final TimetableAudience audience;

  const CalendarEvent({
    required this.id,
    required this.kind,
    required this.title,
    required this.date,
    required this.endDate,
    required this.audience,
    this.start,
  });

  /// Null unless the stored fields make a whole event.
  static CalendarEvent? fromMap(String id, Map<String, dynamic>? data) {
    if (data == null) return null;
    final kind = CalendarEventKind.fromValue(data['kind']);
    final date = SemesterEnd.parse(data['date'] as String?);
    final endDate = SemesterEnd.parse(data['endDate'] as String?);
    final title = data['title'];
    if (kind == null ||
        date == null ||
        endDate == null ||
        endDate.isBefore(date) ||
        title is! String) {
      return null;
    }
    final start = data['start'];
    return CalendarEvent(
      id: id,
      kind: kind,
      title: title,
      date: date,
      endDate: endDate,
      start: start is int && start >= 0 && start < 1440 ? start : null,
      audience: TimetableAudience.fromValue(data['audience'] as String?),
    );
  }

  /// The fields to store; the repository adds who and when.
  Map<String, dynamic> toMap() => {
        'kind': kind.value,
        'title': title,
        'date': SemesterEnd.format(date),
        'endDate': SemesterEnd.format(endDate),
        if (start != null) 'start': start,
        'audience': audience.value,
      };

  /// True when [day] (a date only) falls from [date] to [endDate].
  bool coversDay(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(date) && !d.isAfter(endDate);
  }

  /// A student (or a parent) is not told about staff-only entries; staff see
  /// everything that is published.
  bool concerns({required bool student}) =>
      !student || audience != TimetableAudience.staff;
}
