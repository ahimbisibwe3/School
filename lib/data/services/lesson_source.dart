import 'package:material_ui/material_ui.dart' show DateUtils;

import '../../core/utils/next_lesson.dart';
import '../models/semester_calendar.dart';
import '../models/timetable.dart';
import '../repositories/semester_calendar_repository.dart';
import '../repositories/timetable_repository.dart';
import '../repositories/tutor_repository.dart';

/// Whose lessons to read: a student's class, or a tutor's own subjects.
class LessonOwner {
  final String? tutorId;
  final String programme;
  final int year;
  final int semester;

  const LessonOwner.student({
    required this.programme,
    required this.year,
    required this.semester,
  }) : tutorId = null;

  const LessonOwner.tutor(String this.tutorId)
      : programme = '',
        year = 0,
        semester = 0;

  bool get isStudent => tutorId == null;
}

/// The lessons of the published class timetables that concern [owner]. Empty
/// outside the semester's dates.
Future<List<Lesson>> lessonsFor(LessonOwner owner) async {
  final calendar = await _calendar();
  final today = DateUtils.dateOnly(DateTime.now());
  final start = calendar?.dateOf(CalendarDate.startsOn);
  final end = calendar?.dateOf(CalendarDate.endsOn);
  if (start != null && today.isBefore(start)) return const [];
  if (end != null && today.isAfter(end)) return const [];

  Set<String>? mine;
  final tutorId = owner.tutorId;
  if (tutorId != null) {
    final assigned =
        await TutorRepository().watchAssignmentsForTutor(tutorId).first;
    mine = {for (final a in assigned) a.subjectId};
    if (mine.isEmpty) return const [];
  }

  final tables = await TimetableRepository().fetchPublished(
    audiences: [
      TimetableAudience.everyone,
      TimetableAudience.students,
      if (tutorId != null) TimetableAudience.staff,
    ],
  );
  bool ofClass(Timetable t) =>
      !owner.isStudent ||
      ((t.programType.isEmpty || t.programType == owner.programme) &&
          (t.year == 0 || t.year == owner.year) &&
          (t.semester == 0 || t.semester == owner.semester));
  return [
    for (final t in tables)
      if (t.type == TimetableType.classTimetable && ofClass(t))
        for (final l in lessonsIn(t))
          if (mine == null || mine.contains(l.subjectId)) l,
  ];
}

/// How many days of alerts to set: to the semester's end, so a phone that is
/// not opened still rings. Ten weeks when no end date is set.
Future<int> daysToPlan() async {
  final end = (await _calendar())?.dateOf(CalendarDate.endsOn);
  if (end == null) return 70;
  final days = end.difference(DateUtils.dateOnly(DateTime.now())).inDays + 1;
  return days.clamp(7, 120);
}

Future<SemesterCalendar?> _calendar() async {
  try {
    return await SemesterCalendarRepository().watch().first;
  } catch (_) {
    return null;
  }
}
