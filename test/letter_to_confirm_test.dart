import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/admission.dart';
import 'package:school_app/data/models/letter_to_confirm.dart';

void main() {
  test('reads a letter waiting for the Bursar with its class values', () {
    final letter = LetterToConfirm.fromJson({
      'id': 'a1',
      'reference': 'REF-1',
      'fullName': 'Jane Doe',
      'intake': 'JULY27',
      'letter': {
        'className': 'Year 1 Direct Nursing',
        'semester': 'Semester 1, July 2027',
        'startDate': '2027-08-02',
        'subjects': ['Anatomy'],
        'schoolInfo': 'Reporting time is 8am.',
      },
      'setup': {
        'tuition': 1500000,
        'lines': [
          {'name': 'Tuition', 'amount': 1200000},
          {'name': 'Functional fees', 'amount': 300000},
        ],
        'requirements': [
          {'id': 'r1', 'name': 'Surgical gloves', 'quantity': '2 boxes'},
        ],
        'autoConfirm': false,
      },
    });
    expect(letter.fullName, 'Jane Doe');
    expect(letter.className, 'Year 1 Direct Nursing');
    expect(letter.setup?.tuition, 1500000);
    expect(letter.setup?.lines.length, 2);
    expect(letter.setup?.requirements.first.quantity, '2 boxes');
  });

  test('reads the program so the class history can be opened', () {
    expect(
      LetterToConfirm.fromJson({
        'id': 'a1',
        'letter': {'track': 'diplomaDirectNursing', 'subjects': <String>[]},
      }).track,
      ProgramType.diplomaDirectNursing,
    );
    expect(
      LetterToConfirm.fromJson({
        'id': 'a1',
        'letter': {'track': 'nonsense', 'subjects': <String>[]},
      }).track,
      isNull,
    );
  });

  test('a class that is not set up gives no setup', () {
    final letter = LetterToConfirm.fromJson({
      'id': 'a1',
      'letter': {'subjects': <String>[]},
      'setup': null,
    });
    expect(letter.setup, isNull);
  });

  test('an application reports where its letter stands', () {
    expect(const AdmissionRecord({'id': 'a'}).letterStatus, '');
    expect(
      const AdmissionRecord({
        'id': 'a',
        'letter': {'status': 'awaiting_review', 'track': 'nursing'},
      }).letterStatus,
      'awaiting_review',
    );
  });
}
