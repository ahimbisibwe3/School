part of 'next_up_card.dart';

/// Reads the lessons that concern this student or tutor. Empty outside the
/// semester's dates.
Future<List<Lesson>> _lessonsFor(StudentRecord? student, String? tutorId) async {
  if (!await _inSemester()) return const [];

  Set<String>? mine;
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
      student == null ||
      ((t.programType.isEmpty || t.programType == student.programType.name) &&
          (t.year == 0 || t.year == student.year) &&
          (t.semester == 0 || t.semester == student.semester));
  return [
    for (final t in tables)
      if (t.type == TimetableType.classTimetable && ofClass(t))
        for (final l in lessonsIn(t))
          if (mine == null || mine.contains(l.subjectId)) l,
  ];
}

/// True when the dates are not set or cannot be read.
Future<bool> _inSemester() async {
  try {
    final calendar = await SemesterCalendarRepository().watch().first;
    final today = DateUtils.dateOnly(DateTime.now());
    final start = calendar.dateOf(CalendarDate.startsOn);
    final end = calendar.dateOf(CalendarDate.endsOn);
    return !(start != null && today.isBefore(start)) &&
        !(end != null && today.isAfter(end));
  } catch (_) {
    return true;
  }
}
