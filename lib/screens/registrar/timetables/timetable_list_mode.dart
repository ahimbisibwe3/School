import '../../../core/constants/academic_structure.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/timetable.dart';

/// Viewer type; sets what is listed and allowed.
enum TimetableListMode {
  /// Registrar: everything incl. drafts; create, publish, duplicate, delete.
  registrar,

  /// Principal: everything incl. drafts, view only.
  principal,

  /// Student: published, own class only.
  student,

  /// Tutors and staff: all published.
  staff,

  /// Anyone, no sign-in: published and marked public.
  everyone,
}

/// "Certificate – Nursing · Year 1 · Sem 2", or '' when it applies to all.
String trackText(Timetable t) {
  final parts = <String>[];
  if (t.programType.isNotEmpty) {
    String? label;
    for (final p in ProgramType.values) {
      if (p.name == t.programType) label = kTrackDefinitions[p]?.label;
    }
    parts.add(label ?? t.programType);
  }
  if (t.year > 0) parts.add('Year ${t.year}');
  if (t.semester > 0) parts.add('Sem ${t.semester}');
  return parts.join(' · ');
}

bool matchesStudent(Timetable t, StudentRecord s) =>
    (t.programType.isEmpty || t.programType == s.programType.name) &&
    (t.year == 0 || t.year == s.year) &&
    (t.semester == 0 || t.semester == s.semester);

String modeTitle(TimetableListMode mode) {
  switch (mode) {
    case TimetableListMode.registrar:
    case TimetableListMode.principal:
      return 'Timetables and calendars';
    case TimetableListMode.student:
    case TimetableListMode.staff:
    case TimetableListMode.everyone:
      return 'Timetables';
  }
}
