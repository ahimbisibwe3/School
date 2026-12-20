import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/core/utils/fee_totals.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';

StudentFee _fee(int semester, int tuition, int paid,
        {int year = 1, int broughtForward = 0}) =>
    StudentFee(
      id: 'PN12345_Y${year}S$semester',
      paymentNumber: 'PN12345',
      studentNumber: '',
      name: 'Mary Achieng',
      programType: ProgramType.values.first,
      year: year,
      semester: semester,
      tuition: tuition,
      broughtForward: broughtForward,
      paid: paid,
    );

void main() {
  test('adds tuition and payments over all semesters', () {
    final t = feeTotals([_fee(1, 1000, 1000), _fee(2, 1000, 400)]);
    expect((t.tuition, t.paid, t.balance), (2000, 1400, 600));
  });

  test('a credit shows as a negative balance', () {
    expect(feeTotals([_fee(1, 1000, 1200)]).balance, -200);
  });

  test('no records give zeros', () {
    expect(feeTotals([]).balance, 0);
  });

  test('an opening balance is part of what is owed', () {
    final f = _fee(1, 1000, 400, broughtForward: 300);
    expect(f.demand, 1300);
    expect(f.balance, 900);
    expect(feeTotals([f]).tuition, 1300);
  });

  test('lists only earlier semesters that still owe, oldest first', () {
    final records = [
      _fee(2, 1000, 1000),
      _fee(1, 1000, 200),
      _fee(1, 1000, 0, year: 2),
      _fee(2, 1000, 0, year: 2),
    ];
    final owing = owingBefore(records, 2, 2);
    expect([for (final f in owing) f.id], ['PN12345_Y1S1', 'PN12345_Y2S1']);
    expect(owingBefore(records, null, 2), isEmpty);
  });
}
