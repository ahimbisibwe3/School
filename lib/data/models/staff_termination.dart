import 'termination.dart';

/// An open proposal to terminate the Registrar, the Bursar or a Director. All
/// the Directors must approve; for a Director, the one leaving is not asked.
class StaffTermination {
  final String id;
  final String staffUid;

  /// 'registrar', 'bursar' or 'director'.
  final String role;
  final TerminationReason reason;
  final String note;
  final List<String> approvals;

  const StaffTermination({
    required this.id,
    required this.staffUid,
    required this.role,
    required this.reason,
    this.note = '',
    this.approvals = const [],
  });

  factory StaffTermination.fromMap(String id, Map<String, dynamic> data) =>
      StaffTermination(
        id: id,
        staffUid: data['staffUid'] as String,
        role: data['role'] as String,
        reason: TerminationReason.values.asNameMap()[data['reason']] ??
            TerminationReason.other,
        note: data['note'] as String? ?? '',
        approvals: List<String>.from(data['approvals'] as List? ?? const []),
      );

  bool get isDirector => role == 'director';

  /// The Directors whose approval counts.
  List<String> voters(List<String> directors) =>
      [for (final d in directors) if (d != staffUid) d];

  int approvedBy(List<String> directors) =>
      voters(directors).where(approvals.contains).length;

  /// Every Director whose approval counts has approved.
  bool isUnanimous(List<String> directors) {
    final needed = voters(directors);
    return needed.isNotEmpty && approvedBy(directors) == needed.length;
  }
}
