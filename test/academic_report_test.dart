import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/academic_report.dart';
import 'package:configsch_mobile_app/data/models/student_record.dart';
import 'package:configsch_mobile_app/data/models/student_status.dart';

StudentRecord _s(String id, ProgramType track, StudentStatus status) =>
    StudentRecord(
      id: id,
      studentNumber: id,
      name: 'Student $id',
      programType: track,
      year: 1,
      semester: 1,
      status: status,
      admittedAt: DateTime(2026, 1, 1),
    );

void main() {
  test('counts students by status and enrolled students by track', () {
    final f = AcademicReport.figures([
      _s('a', ProgramType.certificateNursing, StudentStatus.active),
      _s('b', ProgramType.certificateNursing, StudentStatus.active),
      _s('c', ProgramType.certificateMidwifery, StudentStatus.retake),
      _s('d', ProgramType.certificateNursing, StudentStatus.onLeave),
    ]);
    expect(f['Students on record'], 4);
    expect(f['Enrolled students'], 3);
    expect(f['Status: Active'], 2);
    expect(f['Status: On leave'], 1);
    expect(f['Enrolled in Certificate – Nursing'], 2);
    expect(f['Enrolled in Certificate – Midwifery'], 1);
  });

  test('a status or track with nobody in it is left out', () {
    final f = AcademicReport.figures([
      _s('a', ProgramType.certificateNursing, StudentStatus.active),
    ]);
    expect(f.containsKey('Status: Graduated'), isFalse);
    expect(f.containsKey('Enrolled in Certificate – Midwifery'), isFalse);
  });

  test('periods run by half year, newest first', () {
    expect(ReportPeriod.of(DateTime(2026, 3, 1)), '2026-S1');
    expect(ReportPeriod.of(DateTime(2026, 12, 4)), '2026-S2');
    expect(ReportPeriod.options(DateTime(2026, 12, 4)),
        ['2026-S2', '2026-S1', '2025-S2', '2025-S1']);
  });
}
