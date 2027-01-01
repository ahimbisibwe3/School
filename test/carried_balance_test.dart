import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/carried_balance.dart';

void main() {
  const item = BalanceItem(name: 'Ream of paper', quantity: 2);

  test('both boxes ticked is clear and valid', () {
    const b = CarriedBalance.clear('20270905-0900-class-DND-Y1', 'DND2026001');
    expect(b.isClear, isTrue);
    expect(b.problems, isEmpty);
    expect(b.id, '20270905-0900-class-DND-Y1_DND2026001');
  });

  test('an unticked box with an amount and items is valid', () {
    const b = CarriedBalance(
      semester: '20270905-0900-class-DND-Y1',
      paymentNumber: 'DND2026001',
      tuitionClear: false,
      tuitionBehind: 150000,
      requirementsClear: false,
      requirementsBehind: [item],
    );
    expect(b.problems, isEmpty);
    expect(b.isClear, isFalse);
  });

  test('a ticked box cannot carry an amount or items', () {
    const b = CarriedBalance(
      semester: '20270905-0900-class-DND-Y1',
      paymentNumber: 'DND2026001',
      tuitionClear: true,
      tuitionBehind: 5000,
      requirementsClear: true,
      requirementsBehind: [item],
    );
    expect(b.problems.length, 2);
  });

  test('an unticked box must say what is left', () {
    const b = CarriedBalance(
      semester: '20270905-0900-class-DND-Y1',
      paymentNumber: 'DND2026001',
      tuitionClear: false,
      requirementsClear: false,
    );
    expect(b.problems.length, 2);
  });

  test('items need a name and a number of 1 or more', () {
    const b = CarriedBalance(
      semester: '20270905-0900-class-DND-Y1',
      paymentNumber: 'DND2026001',
      tuitionClear: true,
      requirementsClear: false,
      requirementsBehind: [BalanceItem(name: ' ', quantity: 0)],
    );
    expect(b.problems.length, 1);
  });

  test('bad circular id or payment code is refused', () {
    const b = CarriedBalance.clear('2027-13', 'ab');
    expect(b.problems.length, 2);
  });

  test('toMap and fromMap round trip', () {
    const b = CarriedBalance(
      semester: '20270905-0900-class-DND-Y1',
      paymentNumber: 'DND2026001',
      tuitionClear: false,
      tuitionBehind: 90000,
      requirementsClear: false,
      requirementsBehind: [item],
    );
    final back = CarriedBalance.fromMap(b.toMap());
    expect(back.toMap(), b.toMap());
    expect(back.requirementsBehind.single.quantity, 2);
  });
}
