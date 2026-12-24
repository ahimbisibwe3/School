import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/circular_class_suggestion.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

StudentRecord s(
  String n,
  ProgramType type,
  num? set, {
  int year = 1,
  int semester = 1,
  StudentStatus status = StudentStatus.active,
  String? movedTo,
}) =>
    StudentRecord(
      id: n,
      admissionNumber: n,
      name: n,
      programType: type,
      year: year,
      semester: semester,
      status: status,
      admittedAt: DateTime(2026, 1, 1),
      setNumber: set,
      movedTo: movedTo,
    );

void main() {
  test('a set gives one class per track, year and semester it has', () {
    final classes = classesOfSet([
      s('a', ProgramType.values.first, 6),
      s('b', ProgramType.values.first, 6),
      s('c', ProgramType.values.first, 6, year: 2),
      s('d', ProgramType.values.first, 7),
    ], 6);
    expect(classes.map((c) => (c.year, c.semester)), [(1, 1), (2, 1)]);
  });

  test('students who left, moved or are in a retake set are not counted', () {
    final t = ProgramType.values.first;
    expect(classesOfSet([s('a', t, 6, movedTo: 'x')], 6), isEmpty);
    expect(classesOfSet([s('b', t, 6.5)], 6), isEmpty);
    expect(classesOfSet([s('c', t, null)], 6), isEmpty);
  });
}
