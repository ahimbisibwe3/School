import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';

void main() {
  test('the date paid wins over the time it was recorded', () {
    final paid = DateTime(2026, 12, 1, 9, 30);
    final recorded = DateTime(2026, 12, 5, 14, 0);
    final p = FeePayment(
      amount: 100,
      method: PaymentMethod.bank,
      reference: 'R1',
      recordedAt: recorded,
      paidAt: paid,
    );
    expect(p.when, paid);
  });

  test('an older payment without a date falls back to when it was recorded', () {
    final recorded = DateTime(2026, 12, 5, 14, 0);
    final p = FeePayment(
      amount: 100,
      method: PaymentMethod.bank,
      reference: 'R1',
      recordedAt: recorded,
    );
    expect(p.when, recorded);
  });
}
