import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/student_name_check.dart';

void main() {
  const students = ['Mary Akello', 'Peter Ssemakula', 'Grace'];

  test('finds a student named in any order and any case', () {
    expect(studentsNamedIn('Get well soon, mary AKELLO!', students), ['Mary Akello']);
    expect(studentsNamedIn('Ssemakula, Peter is in the sick bay', students), ['Peter Ssemakula']);
  });

  test('a first name alone, or a one-word name, is not enough', () {
    expect(studentsNamedIn('Mary brought the forms. Grace was there.', students), isEmpty);
  });

  test('a general health message names nobody', () {
    expect(studentsNamedIn('Malaria week: sleep under a net and wash your hands.', students), isEmpty);
  });

  test('finds an admission number', () {
    expect(mentionsAdmissionNumber('Student ADM-JULY26-CN-001 has fever'), isTrue);
    expect(mentionsAdmissionNumber('adm-jan26-dnd-013'), isTrue);
    expect(mentionsAdmissionNumber('Admission opens in January'), isFalse);
  });
}
