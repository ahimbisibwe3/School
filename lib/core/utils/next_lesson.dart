import '../../data/models/timetable.dart';

/// One lesson of a class timetable, on a weekday (1 = Monday).
class Lesson {
  final int weekday;
  final int start;
  final int? end;
  final String subjectId;
  final String name;
  final String className;

  const Lesson({
    required this.weekday,
    required this.start,
    required this.subjectId,
    required this.name,
    this.end,
    this.className = '',
  });
}

const _days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

/// The lessons of a class timetable: a picked subject, in a column headed by a
/// day, in a row whose time box has a start time. Typed text is not a lesson.
List<Lesson> lessonsIn(Timetable table) {
  final lessons = <Lesson>[];
  for (var c = 1; c < table.cols; c++) {
    final head = table.cell(0, c).text.trim().toLowerCase();
    final day = _days.indexWhere(head.startsWith);
    if (day < 0) continue;
    for (var r = 1; r < table.rows; r++) {
      final time = table.cell(r, 0);
      final cell = table.cell(r, c);
      if (time.start == null || cell.subjectId.isEmpty) continue;
      lessons.add(Lesson(
        weekday: day + 1,
        start: time.start!,
        end: time.end,
        subjectId: cell.subjectId,
        name: cell.text.trim(),
        className: table.title,
      ));
    }
  }
  return lessons;
}

/// The lesson going on now, or else the next one within a week, with its day.
/// A day for which [skipDay] is true (a holiday) has no lessons.
({Lesson lesson, DateTime day})? nextLesson(
  List<Lesson> lessons,
  DateTime now, {
  bool Function(DateTime day)? skipDay,
}) {
  final minute = now.hour * 60 + now.minute;
  for (var ahead = 0; ahead <= 7; ahead++) {
    final day = DateTime(now.year, now.month, now.day + ahead);
    if (skipDay != null && skipDay(day)) continue;
    final open = [
      for (final l in lessons)
        if (l.weekday == day.weekday &&
            (ahead > 0 || (l.end ?? l.start + 1) > minute))
          l,
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (open.isNotEmpty) return (lesson: open.first, day: day);
  }
  return null;
}
