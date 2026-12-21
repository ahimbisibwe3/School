import 'carried_balance.dart';
import 'circular.dart';
import 'circular_receipt.dart';
import 'circular_requirement.dart';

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

  /// Nothing is pending, so there is nothing to remind about.
  bool get isEmpty =>
      tuitionOwed <= 0 &&
      tuitionBehind <= 0 &&
      requirementsMissing.isEmpty &&
      requirementsBehind.isEmpty;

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
      CircularReminder(
        semester: semester,
        paymentNumber: paymentNumber,
        seq: seq,
        classKey: classKey,
        tuitionOwed: tuition > paid ? tuition - paid : 0,
        tuitionBehind: balance?.tuitionBehind ?? 0,
        requirementsMissing: [
          for (final r in receipt?.missing(required) ?? required)
            PendingItem(name: r.name, quantity: r.quantity),
        ],
        requirementsBehind: [
          for (final b in balance?.requirementsBehind ?? const <BalanceItem>[])
            PendingItem(name: b.name, quantity: '${b.quantity}'),
        ],
        note: note.trim(),
      );

  factory CircularReminder.fromMap(
    Map<String, dynamic> m, {
    DateTime? sentAt,
  }) {
    List<PendingItem> items(Object? v) => [
          for (final i in v as List? ?? const [])
            PendingItem.fromMap(Map<String, dynamic>.from(i as Map)),
        ];
    return CircularReminder(
      semester: m['semester'] as String,
      paymentNumber: m['paymentNumber'] as String,
      seq: (m['seq'] as num).toInt(),
      classKey: m['classKey'] as String? ?? '',
      tuitionOwed: (m['tuitionOwed'] as num?)?.toInt() ?? 0,
      tuitionBehind: (m['tuitionBehind'] as num?)?.toInt() ?? 0,
      requirementsMissing: items(m['requirementsMissing']),
      requirementsBehind: items(m['requirementsBehind']),
      note: m['note'] as String? ?? '',
      sentAt: sentAt,
    );
  }

  /// Without the time sent and the stamp, which the repository adds.
  Map<String, dynamic> toMap() => {
        'semester': semester,
        'paymentNumber': paymentNumber,
        'seq': seq,
        'classKey': classKey,
        'tuitionOwed': tuitionOwed,
        'tuitionBehind': tuitionBehind,
        'requirementsMissing': [for (final i in requirementsMissing) i.toMap()],
        'requirementsBehind': [for (final i in requirementsBehind) i.toMap()],
        'note': note,
      };

  List<String> get problems => [
        if (!Circular.isCircularId(semester))
          'Use the month the circular is for, like 2027-09.',
        if (!RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(paymentNumber))
          'Enter the payment code (4 to 10 letters or digits).',
        if (seq < 1 || seq > maxPerStudent)
          'A student can be sent at most $maxPerStudent reminders.',
        if (classKey.isEmpty) 'Say which class the student is in.',
        if (isEmpty) 'This student owes nothing, so there is nothing to send.',
        if (tuitionOwed < 0 ||
            tuitionOwed > 1000000000 ||
            tuitionBehind < 0 ||
            tuitionBehind > 1000000000)
          'An amount is out of range.',
        if (requirementsMissing.length > 40 || requirementsBehind.length > 40)
          'Too many items are listed (up to 40).',
        if (note.length > 300) 'The note is longer than 300 characters.',
      ];
}
