import 'termination.dart';

/// An open proposal to terminate the Deputy. No replacement is named: the
/// school can run without a Deputy until the Directors appoint another.
class DeputyTermination {
  final String id;
  final String deputyUid;
  final TerminationReason reason;
  final String note;
  final List<String> approvals;

  const DeputyTermination({
    required this.id,
    required this.deputyUid,
    required this.reason,
    this.note = '',
    this.approvals = const [],
  });

  factory DeputyTermination.fromMap(String id, Map<String, dynamic> data) =>
      DeputyTermination(
        id: id,
        deputyUid: data['deputyUid'] as String,
        reason: TerminationReason.values.asNameMap()[data['reason']] ??
            TerminationReason.other,
        note: data['note'] as String? ?? '',
        approvals: List<String>.from(data['approvals'] as List? ?? const []),
      );

  int approvedBy(List<String> directors) =>
      directors.where(approvals.contains).length;

  /// Every Director has approved.
  bool isUnanimous(List<String> directors) =>
      directors.isNotEmpty && approvedBy(directors) == directors.length;
}
