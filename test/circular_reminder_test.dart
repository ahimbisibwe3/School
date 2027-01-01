import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular_receipt.dart';
import 'package:school_app/data/models/circular_reminder.dart';
import 'package:school_app/data/models/circular_requirement.dart';

const cid = '20270105-0900-class-DNE-Y1';

const gloves = CircularRequirement(id: 'r1', name: 'Gloves', quantity: '2 boxes');
const brooms = CircularRequirement(id: 'r2', name: 'Brooms', quantity: '2');

CircularReminder compute({
  int tuition = 1280000,
  int paid = 500000,
  CircularReceipt? receipt,
  CarriedBalance? balance,
  int seq = 1,
}) =>
    CircularReminder.compute(
      semester: cid, paymentNumber: 'PN12345', seq: seq,
      classKey: 'certificateNursing_Y1S2', tuition: tuition, paid: paid,
      required: const [gloves, brooms], receipt: receipt, balance: balance,
    );

void main() {
  test('owed tuition is the class total less what is paid', () {
    expect(compute().tuitionOwed, 780000);
    expect(compute(paid: 1280000).tuitionOwed, 0);
    expect(compute(paid: 2000000).tuitionOwed, 0);
  });

  test('requirements missing are those not yet brought', () {
    expect(compute().requirementsMissing.length, 2);
    const receipt = CircularReceipt(
      semester: cid, paymentNumber: 'PN12345', items: {'r1': CircularReceipt.all},
    );
    final r = compute(receipt: receipt);
    expect(r.requirementsMissing.single.name, 'Brooms');
  });

  test('a balance from before is carried into the reminder', () {
    const balance = CarriedBalance(
      semester: cid, paymentNumber: 'PN12345', tuitionClear: false,
      tuitionBehind: 150000, requirementsClear: false,
      requirementsBehind: [BalanceItem(name: 'Mop', quantity: 3)],
    );
    final r = compute(balance: balance);
    expect(r.tuitionBehind, 150000);
    expect(r.requirementsBehind.single.quantity, '3');
  });

  test('a student who owes nothing is not sent a reminder', () {
    const receipt = CircularReceipt(
      semester: cid, paymentNumber: 'PN12345',
      items: {'r1': CircularReceipt.all, 'r2': CircularReceipt.all},
    );
    final r = compute(paid: 1280000, receipt: receipt);
    expect(r.isEmpty, isTrue);
    expect(r.problems.length, 1);
  });

  test('a reminder with something owed is valid; id is circular id_code_n', () {
    final r = compute(seq: 3);
    expect(r.problems, isEmpty);
    expect(r.id, '${cid}_PN12345_3');
    expect(compute(seq: 31).problems.length, 1);
  });

  test('round trip', () {
    final r = compute();
    expect(CircularReminder.fromMap(r.toMap()).toMap(), r.toMap());
  });
}
