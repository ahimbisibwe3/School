import 'carried_balance.dart';
import 'circular_class.dart';
import 'circular_issue.dart';
import 'circular_receipt.dart';
import 'circular_requirement.dart';
import 'student_fee.dart';

part 'balance_suggestion_from.dart';

/// A circular the student was given earlier, with what he brought for it.
class EarlierCircular {
  final CircularIssue issue;
  final CircularReceipt? receipt;

  /// What was saved as owed on that circular.
  final CarriedBalance? balance;

  const EarlierCircular(this.issue, [this.receipt, this.balance]);
}

/// What the records say a student still owes from before. Only a suggestion:
/// the Bursar confirms or changes it, and nothing is saved from here.
class BalanceSuggestion {
  /// Whole UGX; 0 when nothing is behind or there is no earlier record.
  final int tuitionBehind;

  /// The earlier fee record the figure comes from, like `Year 1, semester 1`;
  /// null when the student has none before this class.
  final String? tuitionFrom;
  final List<BalanceItem> requirementsBehind;

  /// An earlier built circular was checked, so an empty list means the
  /// student brought everything, not that nothing is known.
  final bool requirementsKnown;

  const BalanceSuggestion({
    this.tuitionBehind = 0,
    this.tuitionFrom,
    this.requirementsBehind = const [],
    this.requirementsKnown = false,
  });

  /// The records gave something to go on.
  bool get hasRecords => tuitionFrom != null || requirementsKnown;

  /// The suggestion in the shape the Bursar saves, for [semester] (a circular
  /// id) and [paymentNumber].
  CarriedBalance toBalance(String semester, String paymentNumber) =>
      CarriedBalance(
        semester: semester,
        paymentNumber: paymentNumber,
        tuitionClear: tuitionBehind == 0,
        tuitionBehind: tuitionBehind,
        requirementsClear: requirementsBehind.isEmpty,
        requirementsBehind: requirementsBehind,
      );

  /// Tuition: what was left on the newest fee record before [block]'s year
  /// and semester (it already holds anything carried further back).
  /// Requirements: each earlier built circular's requirements the student has
  /// not brought, added up by name. Uploaded files carry no requirements.
  /// Without a [block], every fee record of the student counts (a circular
  /// announces the next semester, so his newest record is the one before).
  /// Circular ids start with the date, so they sort oldest first.
  factory BalanceSuggestion.from({
    required String semester,
    required String paymentNumber,
    CircularClass? block,
    required List<StudentFee> fees,
    List<EarlierCircular> earlier = const [],
  }) =>
      _suggestBalance(semester, paymentNumber, block, fees, earlier);
}
