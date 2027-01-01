part of 'student_listing.dart';

enum StudentSort {
  name('Name'),
  classOrder('Class'),
  status('Tuition status'),
  balance('Balance');

  final String label;
  const StudentSort(this.label);
}

/// Minimum and maximum balance in UGX; either may be open. Overpayments are
/// negative balances, so `max: 0` also finds everyone who has paid in full.
class BalanceRange {
  final int? min;
  final int? max;
  const BalanceRange({this.min, this.max});

  static const BalanceRange any = BalanceRange();

  bool get isAny => min == null && max == null;

  bool contains(int balance) =>
      (min == null || balance >= min!) && (max == null || balance <= max!);
}
