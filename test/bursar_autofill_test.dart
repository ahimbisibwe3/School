import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/admission_number_suggestion.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_class_suggestion.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord student(
  String number,
  String name,
  ProgramType type, {
  int year = 1,
  int semester = 1,
  StudentStatus status = StudentStatus.active,
  String? movedTo,
}) =>
    StudentRecord(
      id: number,
      admissionNumber: number,
      name: name,
      programType: type,
      year: year,
      semester: semester,
      status: status,
      admittedAt: DateTime(2026, 1, 1),
      movedTo: movedTo,
    );

CircularClass block(ProgramType type, int year, int semester) => CircularClass(
      programType: type,
      year: year,
      semester: semester,
      label: 'x',
      lines: const [],
      plan: const CircularPlan(startMinimum: 0),
    );

void main() {
  const nursing = ProgramType.certificateNursing;
  const midwifery = ProgramType.certificateMidwifery;

  group('the class a new block starts at', () {
    test('is the first class with students that has no block', () {
      final students = [
        student('A', 'Ann', nursing, year: 2, semester: 1),
        student('B', 'Bea', nursing, year: 1, semester: 2),
        student('C', 'Cy', midwifery, year: 1),
      ];
      final next = nextClassWithoutBlock(students, const [])!;
      // Track order comes first: Midwifery before Nursing.
      expect(next.type, midwifery);
      expect(next.year, 1);
      expect(next.semester, 1);
    });

    test('skips classes that already have a block, and gives null at the end', () {
      final students = [
        student('A', 'Ann', nursing, year: 1, semester: 2),
        student('B', 'Bea', nursing, year: 2, semester: 1),
      ];
      final next = nextClassWithoutBlock(students, [block(nursing, 1, 2)])!;
      expect(next.year, 2);
      expect(
        nextClassWithoutBlock(
            students, [block(nursing, 1, 2), block(nursing, 2, 1)]),
        isNull,
      );
    });

    test('ignores students who have moved on', () {
      final students = [student('A', 'Ann', nursing, movedTo: 'Z')];
      expect(nextClassWithoutBlock(students, const []), isNull);
    });
  });

  group('the admission number offered for a name', () {
    final students = [
      student('ADM-1', 'Ann  Atim', nursing),
      student('ADM-2', 'Bea Byaruhanga', nursing),
      student('ADM-3', 'Bea Byaruhanga', nursing),
      student('ADM-4', 'Cy Okello', midwifery),
    ];

    test('is offered when one student matches, ignoring case and spacing', () {
      expect(suggestAdmissionNumber('ann atim', nursing, students), 'ADM-1');
    });

    test('is never offered for two matches, another programme or no name', () {
      expect(suggestAdmissionNumber('Bea Byaruhanga', nursing, students), isNull);
      expect(suggestAdmissionNumber('Cy Okello', nursing, students), isNull);
      expect(suggestAdmissionNumber('  ', nursing, students), isNull);
    });
  });
}
