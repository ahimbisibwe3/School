import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/academic_report.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord _s(String id, ProgramType track, StudentStatus status) =>
    StudentRecord(
      id: id,
      admissionNumber: id,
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

  test('a range covers whole days and either end may be open', () {
    final r = ReportRange(from: DateTime(2026, 7, 1), to: DateTime(2026, 12, 15));
    expect(r.contains(DateTime(2026, 7, 1, 0, 5)), isTrue);
    expect(r.contains(DateTime(2026, 12, 15, 23, 59)), isTrue);
    expect(r.contains(DateTime(2026, 6, 30)), isFalse);
    expect(r.contains(DateTime(2026, 12, 16)), isFalse);
    expect(r.startsBefore(DateTime(2026, 6, 30)), isTrue);
    expect(const ReportRange().contains(DateTime(1999, 1, 1)), isTrue);
    expect(const ReportRange().startsBefore(DateTime(1999, 1, 1)), isFalse);
  });

  test('a period name starts from the first day', () {
    expect(ReportRange.labelFor(DateTime(2026, 7, 6)), '2026-07');
    expect(ReportRange.labelFor(DateTime(2027, 1, 11)), '2027-01');
  });
}
