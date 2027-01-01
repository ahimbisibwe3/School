// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/rollover_preview.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord student(
  String id, {
  ProgramType type = ProgramType.certificateNursing,
  int year = 1,
  int semester = 1,
  StudentStatus status = StudentStatus.active,
}) =>
    StudentRecord(
      id: id,
      admissionNumber: 'ADM-JAN26-CN-$id',
      name: 'Student $id',
      programType: type,
      year: year,
      semester: semester,
      status: status,
      admittedAt: DateTime(2026, 1, 5),
    );
