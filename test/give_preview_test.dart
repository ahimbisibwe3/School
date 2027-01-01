import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/give_preview.dart';
import 'package:school_app/data/models/student_fee.dart';

import 'circular_fixtures.dart';

StudentFee fee(String code, String name, int year, int semester, int owed) =>
    StudentFee(
      id: StudentFee.idFor(code, year, semester),
      paymentNumber: code,
      admissionNumber: '',
      name: name,
      programType: ProgramType.diplomaExtensionNursing,
      year: year,
      semester: semester,
      tuition: 1000000,
      paid: 1000000 - owed,
    );

void main() {
  final block = dneYear1();
  CircularClass? only(StudentFee f) => block;

  test('a balance the Bursar saved is used as it is, not marked as filled in',
      () {
    final saved = {
      'A1': const CarriedBalance(
        semester: 'c',
        paymentNumber: 'A1',
        tuitionClear: false,
        tuitionBehind: 300000,
        requirementsClear: true,
      ),
    };
    final f = fee('A1', 'Ann', 1, 1, 0);
    final p = GivePreview.build(
      waiting: [f],
      blockFor: only,
      semester: 'c',
      saved: saved,
      allFees: [f],
      earlier: const {},
    );
    expect(p.count, 1);
    expect(p.rows.single.autoFilled, isFalse);
    expect(p.arrearsTotal, 300000);
    expect(p.autoFilled, isEmpty);
  });

  test('tuition left on his last record is filled in and listed to check', () {
    final old = fee('B2', 'Ben', 1, 1, 400000);
    final p = GivePreview.build(
      waiting: [old],
      blockFor: only,
      semester: 'c',
      saved: const {},
      allFees: [old],
      earlier: const {},
    );
    expect(p.rows.single.autoFilled, isTrue);
    expect(p.arrearsTotal, 400000);
    expect(p.autoFilled.map((r) => r.fee.name), ['Ben']);
  });

  test('a student with two records is counted once, at his newest', () {
    final a = fee('C3', 'Cara', 1, 1, 0);
    final b = fee('C3', 'Cara', 1, 2, 0);
    final p = GivePreview.build(
      waiting: [a, b],
      blockFor: only,
      semester: 'c',
      saved: const {},
      allFees: [a, b],
      earlier: const {},
    );
    expect(p.count, 1);
    expect(p.rows.single.fee.semester, 2);
    expect(p.feesTotal, block.total);
    expect(p.perClass.values.single, 1);
  });

  test('a student with no class block is left out', () {
    final f = fee('D4', 'Dan', 3, 2, 0);
    final p = GivePreview.build(
      waiting: [f],
      blockFor: (_) => null,
      semester: 'c',
      saved: const {},
      allFees: [f],
      earlier: const {},
    );
    expect(p.count, 0);
  });
}
