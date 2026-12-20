import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/carried_balance.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';
import 'package:configsch_mobile_app/screens/bursar/circular/balance_rows.dart';

StudentFee fee(String code, String name, int year, int semester, int owed) =>
    StudentFee(
      id: StudentFee.idFor(code, year, semester),
      paymentNumber: code,
      studentNumber: '',
      name: name,
      programType: ProgramType.diplomaDirectNursing,
      year: year,
      semester: semester,
      tuition: 1000000,
      paid: 1000000 - owed,
    );

void main() {
  const sem = '2027-01';
  final fees = [
    fee('AAAA11', 'Zed', 1, 1, 0),
    fee('AAAA11', 'Zed', 1, 2, 300000),
    fee('BBBB22', 'amy', 2, 1, 0),
    fee('CCCC33', 'Bob', 1, 2, 500000),
  ];

  test('one row per payment code, from the newest record, by name', () {
    final rows = balanceRows(fees, const {});
    expect(rows.map((r) => r.name), ['amy', 'Bob', 'Zed']);
    expect(rows.last.latestBalance, 300000);
  });

  test('saved balances attach to their row', () {
    final saved = {'BBBB22': const CarriedBalance.clear(sem, 'BBBB22')};
    final rows = balanceRows(fees, saved);
    expect(
      rows.firstWhere((r) => r.paymentNumber == 'BBBB22').saved,
      isNotNull,
    );
    expect(rows.firstWhere((r) => r.paymentNumber == 'AAAA11').saved, isNull);
  });

  test('tick all skips anyone who already has a saved balance', () {
    final owing = CarriedBalance(
      semester: sem,
      paymentNumber: 'CCCC33',
      tuitionClear: false,
      tuitionBehind: 500000,
      requirementsClear: true,
    );
    final rows = balanceRows(fees, {'CCCC33': owing});
    final ticked = tickAll(sem, rows);
    expect(ticked.map((b) => b.paymentNumber), ['BBBB22', 'AAAA11']);
    expect(ticked.every((b) => b.isClear && b.problems.isEmpty), isTrue);
  });

  test('filters by search and by state', () {
    final owing = CarriedBalance(
      semester: sem,
      paymentNumber: 'CCCC33',
      tuitionClear: false,
      tuitionBehind: 500000,
      requirementsClear: true,
    );
    final rows = balanceRows(fees, {
      'CCCC33': owing,
      'BBBB22': const CarriedBalance.clear(sem, 'BBBB22'),
    });
    expect(filterRows(rows, 'zed', BalanceFilter.all).length, 1);
    expect(filterRows(rows, 'bbbb', BalanceFilter.all).length, 1);
    expect(filterRows(rows, '', BalanceFilter.notSet).single.name, 'Zed');
    expect(filterRows(rows, '', BalanceFilter.behind).single.name, 'Bob');
    expect(filterRows(rows, '', BalanceFilter.clear).single.name, 'amy');
  });
}
