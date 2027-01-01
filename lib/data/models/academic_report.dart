import '../../core/constants/academic_structure.dart';
import 'student_record.dart';
import 'student_status.dart';

/// The dates a report covers, first day to last day, either end left open.
/// They start from the school's semester calendar and the Principal can
/// change them; nothing here assumes how the year is divided.
class ReportRange {
  final DateTime? from;
  final DateTime? to;

  const ReportRange({this.from, this.to});

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// [date] falls on or after [from] and on or before [to], whole days.
  bool contains(DateTime date) {
    final day = _day(date);
    if (from != null && day.isBefore(_day(from!))) return false;
    if (to != null && day.isAfter(_day(to!))) return false;
    return true;
  }

  /// [date] is before the first day, so it belongs to an earlier period.
  bool startsBefore(DateTime date) =>
      from != null && _day(date).isBefore(_day(from!));

  /// A period name made from its start, like `2026-07`. It is only a
  /// starting point; the Principal types over it freely.
  static String labelFor(DateTime start) =>
      '${start.year}-${start.month.toString().padLeft(2, '0')}';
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
