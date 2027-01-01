// ignore_for_file: unused_import
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/coursework.dart';
import 'package:school_app/data/models/result_document.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';
import 'package:school_app/data/models/uhpab.dart';

void main() {
  final student = StudentRecord(
    id: '1',
    admissionNumber: 'ABC/1',
    name: 'Mary (Achieng)',
    programType: ProgramType.certificateNursing,
    year: 1,
    semester: 2,
    status: StudentStatus.active,
    admittedAt: DateTime(2026),
  );
  UhpabUnit board(String id, int semester, double mark,
          {bool published = true}) =>
      UhpabUnit(
        subjectId: id,
        subjectName: 'Unit $id',
        year: 1,
        semester: semester,
        mark: mark,
        published: published,
      );
  const coursework = [
    CourseworkEntry(
      admissionNumber: 'ABC/1',
      subjectId: 'a',
      subjectName: 'Unit a',
      programType: 'certificateNursing',
      year: 1,
      semester: 1,
      marks: CourseworkMarks({'practical': 8, 'clinical': 7}),
      published: true,
    ),
  ];
  ResultDocument build({(int, int)? only, List<UhpabUnit>? uhpab}) =>
      ResultDocument.build(
        student: student,
        template: DocumentTemplate.defaults,
        coursework: coursework,
        uhpab: uhpab ??
            [board('a', 1, 80), board('b', 1, 50), board('c', 2, 70)],
        issued: '28 November 2026',
        only: only,
      );
  test('the official photo is printed beside the logo', () {
    final jpeg = File('assets/images/school_logo.jpg').readAsBytesSync();
    final pdf = latin1.decode(resultPdf(build(), logo: jpeg, photo: jpeg));
    expect(pdf, contains('/Logo Do'));
    expect(pdf, contains('/Photo Do'));
  });
}
