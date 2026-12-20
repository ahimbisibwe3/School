import 'academic_report.dart' show ReportPeriod;
import 'lifecycle_log.dart';
import 'student_record.dart';
import 'student_status.dart';

/// The figures of a student lifecycle report. Plain counts only: no names, no
/// student numbers and no reasons leave the Registrar's records.
class LifecycleFigures {
  LifecycleFigures._();

  /// Admissions and publish-time changes are those dated in [period] (as
  /// `2026-S1`), each counting people, not papers. The "(now)" figures are the
  /// student records as they stand.
  static Map<String, int> figures({
    required List<StudentRecord> students,
    required List<LoggedChange> changes,
    required String period,
  }) {
    int changed(LogKind kind) => {
          for (final c in changes)
            if (c.kind == kind && ReportPeriod.of(c.at) == period) c.personId,
        }.length;
    // A record that was re-entered is closed; the new one stands for it.
    final current = students.where((s) => s.movedTo == null).toList();
    int now(StudentStatus status) =>
        current.where((s) => s.status == status).length;

    return {
      // A re-entry keeps the admission date, so it is not a new admission.
      'New admissions in this period': students
          .where((s) =>
              s.reentryOf == null && ReportPeriod.of(s.admittedAt) == period)
          .length,
      'Pushed back at publishing': changed(LogKind.pushback),
      'Terminated at publishing': changed(LogKind.termination),
      'Completed course at publishing': changed(LogKind.completed),
      'Given a retake at publishing': changed(LogKind.retake),
      'Missed a paper': changed(LogKind.missed),
      'Waiting for re-entry (now)':
          now(StudentStatus.pushedBack) + now(StudentStatus.onLeave),
      'On leave (now)': now(StudentStatus.onLeave),
      'Re-entries (all time)':
          students.where((s) => s.reentryOf != null).length,
      'Transferred out (now)': now(StudentStatus.transferredOut),
      'Course terminated (now)': now(StudentStatus.courseTerminated),
      'Completed course (now)': now(StudentStatus.completedCourse),
      'Graduated (now)': now(StudentStatus.graduated),
    };
  }
}
