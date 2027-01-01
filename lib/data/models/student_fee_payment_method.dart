part of 'student_fee.dart';

enum PaymentMethod {
  bank('Bank'),
  schoolPay('School Pay'),
  correction('Correction'),
  // Kept only so old records still parse. Not offered for new payments.
  mobileMoney('Mobile money'),
  cash('Cash');

  final String label;
  const PaymentMethod(this.label);

  /// What the Bursar can pick for a new payment: bank, the student's School
  /// Pay code, or a correction. Mobile money and cash are no longer taken.
  static const List<PaymentMethod> selectable = [bank, schoolPay, correction];
}
