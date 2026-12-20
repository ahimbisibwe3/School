import '../../core/constants/academic_structure.dart';
import 'student_record.dart';
import 'student_status.dart';

/// The periods a report can cover, as `2026-S1` (January to June) and
/// `2026-S2` (July to December).
class ReportPeriod {
  ReportPeriod._();

  /// This year's two periods and last year's, newest first.
  static List<String> options(DateTime now) => [
        for (final year in [now.year, now.year - 1])
          for (final part in [2, 1]) '$year-S$part',
      ];

  /// The period [date] falls in.
  static String of(DateTime date) =>
      '${date.year}-S${date.month <= 6 ? 1 : 2}';
}

/// The figures of an academic report, counted from the student records.
/// Plain counts only: no names and no marks leave the Registrar's records.
class AcademicReport {
  AcademicReport._();

  static Map<String, int> figures(List<StudentRecord> students) {
    final out = <String, int>{
      'Students on record': students.length,
      'Enrolled students': students.where((s) => s.isEnrolled).length,
    };
    for (final status in StudentStatus.values) {
      final n = students.where((s) => s.status == status).length;
      if (n > 0) out['Status: ${status.label}'] = n;
    }
    for (final track in ProgramType.values) {
      final n = students
          .where((s) => s.isEnrolled && s.programType == track)
          .length;
      if (n > 0) out['Enrolled in ${kTrackDefinitions[track]!.label}'] = n;
    }
    return out;
  }
}
