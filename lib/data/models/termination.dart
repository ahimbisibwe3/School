import 'package:cloud_firestore/cloud_firestore.dart';

/// [name] is stored; must match isTerminationStamp.
enum TerminationReason {
  dismissed('Dismissed or expelled'),
  leftAndAbsent('Left and not coming back'),
  resigned('Resigned'),
  contractEnded('Contract ended'),
  other('Other');

  final String label;
  const TerminationReason(this.label);
}

/// The stamp on a terminated person's record, shown in the Archive.
class Termination {
  final TerminationReason reason;
  final String note;
  final DateTime? at;

  const Termination({required this.reason, this.note = '', this.at});

  /// The limit on the note. The rules check the same.
  static const int maxNote = 500;

  /// Null unless terminated; missing reason = other.
  static Termination? fromRecord(Map<String, dynamic> data) {
    if (data['status'] != 'terminated') return null;
    return Termination(
      reason: TerminationReason.values.asNameMap()[data['terminationReason']] ??
          TerminationReason.other,
      note: data['terminationNote'] as String? ?? '',
      at: (data['terminatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
