part of 'student_fee.dart';

/// One entry of a record's tuition log: the old amount, the new amount and
/// why. Entries are never edited or deleted.
class TuitionChange {
  final int from;
  final int to;
  final String reason;
  final DateTime? recordedAt;

  const TuitionChange({
    required this.from,
    required this.to,
    required this.reason,
    this.recordedAt,
  });

  factory TuitionChange.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return TuitionChange(
      from: data['from'] as int,
      to: data['to'] as int,
      reason: data['reason'] as String,
      // Null for a moment while the server timestamp is pending.
      recordedAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
