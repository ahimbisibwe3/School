part of 'give_preview.dart';

/// One student about to be given a circular, and the balance from before it
/// will carry. [autoFilled] is true when that balance came from the records,
/// not from one the Bursar saved.
class GiveRow {
  final StudentFee fee;
  final CircularClass block;
  final CarriedBalance? balance;
  final bool autoFilled;
  final String? balanceFrom;

  const GiveRow({
    required this.fee,
    required this.block,
    this.balance,
    this.autoFilled = false,
    this.balanceFrom,
  });

  /// Anything carried from before.
  bool get hasArrears =>
      balance != null &&
      (balance!.tuitionBehind > 0 || balance!.requirementsBehind.isNotEmpty);
}
