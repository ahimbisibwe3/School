import 'academic_report.dart' show ReportPeriod;
import 'discipline_case.dart';
import 'discipline_report.dart';
import 'student_record.dart';

/// The figures of a discipline report. Plain counts only: no names, no
/// student numbers and no offence text leave the Registrar's records.
class DisciplineFigures {
  DisciplineFigures._();

  /// [cases] are every case on record; the case counts cover those dated in
  /// [period] (as `2026-S1`). [pendingReports] are the reports still waiting
  /// for the Registrar, counted as they stand now.
  static Map<String, int> figures({
    required List<DisciplineCase> cases,
    required List<DisciplineReport> pendingReports,
    required List<StudentRecord> students,
    required String period,
  }) {
    String? periodOf(DisciplineCase c) {
      final date = DateTime.tryParse(c.date);
      return date == null ? null : ReportPeriod.of(date);
    }

    final inPeriod = [
      for (final c in cases)
        if (periodOf(c) == period) c,
    ];
    final earlierUnresolved = cases.where((c) {
      final p = periodOf(c);
      return p != null && p.compareTo(period) < 0 && c.status != CaseStatus.closed;
    }).length;

    final perStudent = <String, int>{};
    for (final c in inPeriod) {
      perStudent[c.studentNumber] = (perStudent[c.studentNumber] ?? 0) + 1;
    }
    final enrolled = {
      for (final s in students)
        if (s.isEnrolled) s.studentNumber,
    };

    return {
      'Cases in this period': inPeriod.length,
      'Open': inPeriod.where((c) => c.status == CaseStatus.open).length,
      'Under review':
          inPeriod.where((c) => c.status == CaseStatus.underReview).length,
      'Closed': inPeriod.where((c) => c.status == CaseStatus.closed).length,
      'Shown to the student': inPeriod.where((c) => c.visible).length,
      'Students with a case': perStudent.length,
      'Enrolled students with a case':
          perStudent.keys.where(enrolled.contains).length,
      'Students with 2 or more cases':
          perStudent.values.where((n) => n >= 2).length,
      'Unresolved cases from earlier periods': earlierUnresolved,
      'Reports waiting for the Registrar (now)': pendingReports
          .where((r) => r.state == ReportState.pending)
          .length,
    };
  }
}
