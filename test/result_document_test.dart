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
  String detail(ResultDocument d, String label) =>
      d.details.firstWhere((x) => x.label == label).value;
  test('a transcript joins coursework and UHPAB marks and averages points', () {
    final document = build();
    expect(document.title, 'Academic Transcript');
    expect(document.sections.length, 2);
    final first = document.sections.first;
    expect(first.rows.first.coursework, '15');
    expect(first.rows.first.grade, 'A');
    expect(first.summary, 'GPA: 3.50');
    expect(detail(document, 'CGPA'), '3.67');
  });
  test('a result slip has one semester and no CGPA', () {
    final slip = build(only: (1, 2));
    expect(slip.title, 'Semester Result Slip');
    expect(slip.sections.single.heading, 'Year 1, Semester 2');
    expect(slip.details.any((d) => d.label == 'CGPA'), isFalse);
  });
  test('drafts are left out', () {
    final document = build(uhpab: [board('z', 2, 90, published: false)]);
    expect(document.sections.length, 1);
    expect(document.sections.single.rows.single.uhpab, '');
  });
  test('the template keeps saved blanks and fills what is missing', () {
    final template = DocumentTemplate.fromMap({'address': ''});
    expect(template['address'], '');
    expect(template['schoolName'], 'configsch');
  });
}
