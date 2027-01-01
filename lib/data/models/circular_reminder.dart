import 'carried_balance.dart';
import 'circular.dart';
import 'circular_receipt.dart';
import 'circular_requirement.dart';

part 'circular_reminder_is_empty.dart';
part 'circular_reminder_make.dart';

/// A requirement still to bring, with its quantity as the circular words it.
class PendingItem {
  final String name;
  final String quantity;

  const PendingItem({required this.name, required this.quantity});

  factory PendingItem.fromMap(Map<String, dynamic> m) => PendingItem(
        name: m['name'] as String? ?? '',
        quantity: m['quantity']?.toString() ?? '',
      );

  Map<String, dynamic> toMap() => {'name': name, 'quantity': quantity};
}

/// A reminder in the middle of a semester: what one student still owes on the
/// day it is sent. It records the figures of that day and is never changed or
/// deleted; the next reminder is a new one. Stored as
/// `circular_reminders/YYYY-MM_CODE_N`.
class CircularReminder {
  static const maxPerStudent = 30;

  final String semester;
  final String paymentNumber;

  /// 1 for the first reminder of the semester, then 2, 3 ...
  final int seq;
  final String classKey;

  /// This semester's tuition still unpaid (class total less what is paid).
  final int tuitionOwed;

  /// From before: tuition and items still behind, if any.
  final int tuitionBehind;
  final List<PendingItem> requirementsMissing;
  final List<PendingItem> requirementsBehind;
  final String note;
  final DateTime? sentAt;

  const CircularReminder({
    required this.semester,
    required this.paymentNumber,
    required this.seq,
    required this.classKey,
    this.tuitionOwed = 0,
    this.tuitionBehind = 0,
    this.requirementsMissing = const [],
    this.requirementsBehind = const [],
    this.note = '',
    this.sentAt,
  });

  static String idFor(String semester, String paymentNumber, int seq) =>
      '${semester}_${paymentNumber}_$seq';

  String get id => idFor(semester, paymentNumber, seq);

  /// What a student still owes today, from the figures the Bursar holds.
  /// [tuition] and [paid] are his fee record; [required] his class's
  /// requirements; [receipt] what he has brought; [balance] what was behind
  /// from before.
  factory CircularReminder.compute({
    required String semester,
    required String paymentNumber,
    required int seq,
    required String classKey,
    required int tuition,
    required int paid,
    required List<CircularRequirement> required,
    CircularReceipt? receipt,
    CarriedBalance? balance,
    String note = '',
  }) =>
      _reminderCompute(semester, paymentNumber, seq, classKey, tuition, paid,
          required, receipt, balance, note);

  factory CircularReminder.fromMap(
    Map<String, dynamic> m, {
    DateTime? sentAt,
  }) =>
      _reminderFromMap(m, sentAt);

  List<String> get problems => _reminderProblems(this);
}
