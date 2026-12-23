import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/academic_report.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/lifecycle_figures.dart';
import 'package:school_app/data/models/lifecycle_log.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord _s(
  String id,
  StudentStatus status, {
  DateTime? admitted,
  String? reentryOf,
  String? movedTo,
}) =>
    StudentRecord(
      id: id,
      admissionNumber: id,
      name: 'Student $id',
      programType: ProgramType.certificateNursing,
      year: 1,
      semester: 1,
      status: status,
      admittedAt: admitted ?? DateTime(2026, 8, 1),
      reentryOf: reentryOf,
      movedTo: movedTo,
    );

void main() {
  test('counts people in the period and current records only once', () {
    final f = LifecycleFigures.figures(
      students: [
        _s('old', StudentStatus.archived, movedTo: 'new'),
        _s('new', StudentStatus.active, reentryOf: 'old'),
        _s('held', StudentStatus.pushedBack, admitted: DateTime(2026, 2, 1)),
        _s('away', StudentStatus.onLeave),
      ],
      changes: [
        (kind: LogKind.missed, personId: 'a', at: DateTime(2026, 9, 1)),
        (kind: LogKind.missed, personId: 'a', at: DateTime(2026, 9, 1)),
        (kind: LogKind.pushback, personId: 'a', at: DateTime(2026, 9, 1)),
        (kind: LogKind.pushback, personId: 'b', at: DateTime(2026, 3, 1)),
      ],
      range: ReportRange(from: DateTime(2026, 7, 1), to: DateTime(2026, 12, 31)),
    );
    expect(f['New admissions in this period'], 2);
    expect(f['Missed a paper'], 1);
    expect(f['Pushed back at publishing'], 1);
    expect(f['Waiting for re-entry (now)'], 2);
    expect(f['On leave (now)'], 1);
    expect(f['Re-entries (all time)'], 1);
  });
}
