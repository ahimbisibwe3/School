import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/utils/money.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';

StudentFee fee(int tuition, int paid) => StudentFee.fromMap('id', {
      'paymentNumber': 'PN12345',
      'studentNumber': 'JAN26/U028/MCK/001',
      'name': 'Mary',
      'programType': 'certificateNursing',
      'year': 1,
      'semester': 1,
      'tuition': tuition,
      'paid': paid,
    });

void main() {
  test('balance and status follow the figures', () {
    expect(fee(100, 0).status, FeeStatus.notPaid);
    expect(fee(100, 40).status, FeeStatus.partlyPaid);
    expect(fee(100, 40).balance, 60);
    expect(fee(100, 100).status, FeeStatus.cleared);
    expect(fee(100, 130).status, FeeStatus.cleared);
    expect(fee(100, 130).balance, -30);
  });

  test('one record id per student per semester', () {
    expect(StudentFee.idFor('PN12345', 2, 1), 'PN12345_Y2S1');
  });

  test('payment numbers', () {
    expect(StudentFee.normalizeNumber(' pn 12345 '), 'PN12345');
    expect(StudentFee.numberError('1234567890'), isNull);
    expect(StudentFee.numberError('12345678901'), isNotNull);
    expect(StudentFee.numberError('12/45'), isNotNull);
  });

  test('money input', () {
    expect(parseUgx('1,500,000'), 1500000);
    expect(parseUgx('12.5'), isNull);
    expect(parseUgx('-5'), isNull);
    expect(parseUgx('-5', allowNegative: true), -5);
    expect(formatUgx(1500000), 'UGX 1,500,000');
  });

  test('new payments offer only bank, School Pay and correction', () {
    expect(PaymentMethod.selectable,
        [PaymentMethod.bank, PaymentMethod.schoolPay, PaymentMethod.correction]);
    // Old records still parse.
    expect(PaymentMethod.values.byName('cash'), PaymentMethod.cash);
    expect(PaymentMethod.values.byName('mobileMoney'), PaymentMethod.mobileMoney);
  });
}
