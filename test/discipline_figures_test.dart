import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/academic_report.dart';
import 'package:school_app/data/models/discipline_case.dart';
import 'package:school_app/data/models/discipline_figures.dart';
import 'package:school_app/data/models/discipline_report.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord _s(String number, StudentStatus status) => StudentRecord(
      id: number,
      admissionNumber: number,
      name: 'Student $number',
      programType: ProgramType.certificateNursing,
      year: 1,
      semester: 1,
      status: status,
      admittedAt: DateTime(2026, 1, 1),
    );

DisciplineCase _c(
  String id,
  String number,
  String date, {
  CaseStatus status = CaseStatus.open,
  bool visible = false,
}) =>
    DisciplineCase(
      id: id,
      admissionNumber: number,
      date: date,
      offence: 'Late',
      status: status,
      visible: visible,
    );

DisciplineReport _r(String id, ReportState state) => DisciplineReport(
      id: id,
      admissionNumber: 'A/1',
      studentName: 'A',
      date: '2026-03-01',
      offence: 'Late',
      reportedBy: 't1',
      reportedByName: 'T',
      createdAt: DateTime(2026, 3, 1),
      state: state,
    );

void main() {
  final students = [
    _s('A/1', StudentStatus.active),
    _s('B/2', StudentStatus.active),
    _s('C/3', StudentStatus.graduated),
  ];

  test('counts the cases dated in the period, by status and by student', () {
    final f = DisciplineFigures.figures(
      cases: [
        _c('1', 'A/1', '2026-02-10', visible: true),
        _c('2', 'A/1', '2026-04-02', status: CaseStatus.closed),
        _c('3', 'B/2', '2026-05-20', status: CaseStatus.underReview),
        _c('4', 'C/3', '2026-06-30'),
        _c('5', 'B/2', '2026-08-01'),
      ],
      pendingReports: const [],
      students: students,
      range: ReportRange(from: DateTime(2026, 1, 1), to: DateTime(2026, 6, 30)),
    );
    expect(f['Cases in this period'], 4);
    expect(f['Open'], 2);
    expect(f['Under review'], 1);
    expect(f['Closed'], 1);
    expect(f['Shown to the student'], 1);
    expect(f['Students with a case'], 3);
    expect(f['Enrolled students with a case'], 2);
    expect(f['Students with 2 or more cases'], 1);
  });

  test('unresolved cases from earlier periods are counted; closed ones are not',
      () {
    final f = DisciplineFigures.figures(
      cases: [
        _c('1', 'A/1', '2025-11-10'),
        _c('2', 'B/2', '2025-03-10', status: CaseStatus.underReview),
        _c('3', 'C/3', '2025-04-01', status: CaseStatus.closed),
        _c('4', 'A/1', '2026-08-01'),
      ],
      pendingReports: const [],
      students: students,
      range: ReportRange(from: DateTime(2026, 1, 1), to: DateTime(2026, 6, 30)),
    );
    expect(f['Cases in this period'], 0);
    expect(f['Unresolved cases from earlier periods'], 2);
  });

  test('only reports still waiting for the Registrar are counted', () {
    final f = DisciplineFigures.figures(
      cases: const [],
      pendingReports: [
        _r('1', ReportState.pending),
        _r('2', ReportState.pending),
        _r('3', ReportState.verified),
      ],
      students: students,
      range: ReportRange(from: DateTime(2026, 1, 1), to: DateTime(2026, 6, 30)),
    );
    expect(f['Reports waiting for the Registrar (now)'], 2);
  });

  test('nothing on record gives zeros, and a bad date is ignored', () {
    final f = DisciplineFigures.figures(
      cases: [_c('1', 'A/1', 'not-a-date')],
      pendingReports: const [],
      students: students,
      range: ReportRange(from: DateTime(2026, 1, 1), to: DateTime(2026, 6, 30)),
    );
    expect(f['Cases in this period'], 0);
    expect(f['Unresolved cases from earlier periods'], 0);
    expect(f.values.every((n) => n == 0), isTrue);
  });

  test('the figures hold no names, numbers or offence text', () {
    final f = DisciplineFigures.figures(
      cases: [_c('1', 'A/1', '2026-02-10')],
      pendingReports: const [],
      students: students,
      range: ReportRange(from: DateTime(2026, 1, 1), to: DateTime(2026, 6, 30)),
    );
    expect(f.keys.any((k) => k.contains('A/1') || k.contains('Late')), isFalse);
    expect(f.length, lessThanOrEqualTo(80));
  });
}
