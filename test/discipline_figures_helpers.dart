// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/academic_report.dart';
import 'package:school_app/data/models/discipline_case.dart';
import 'package:school_app/data/models/discipline_figures.dart';
import 'package:school_app/data/models/discipline_report.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord s(String number, StudentStatus status) => StudentRecord(
      id: number,
      admissionNumber: number,
      name: 'Student $number',
      programType: ProgramType.certificateNursing,
      year: 1,
      semester: 1,
      status: status,
      admittedAt: DateTime(2026, 1, 1),
    );

DisciplineCase c(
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

DisciplineReport r(String id, ReportState state) => DisciplineReport(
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
