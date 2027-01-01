import 'termination.dart';

/// An open proposal to terminate the Principal, naming the replacement.
class PrincipalTermination {
  final String id;
  final String principalUid;
  final String replacementName;
  final String replacementEmail;
  final TerminationReason reason;
  final String note;
  final List<String> approvals;

  const PrincipalTermination({
    required this.id,
    required this.principalUid,
    required this.replacementName,
    required this.replacementEmail,
    required this.reason,
    this.note = '',
    this.approvals = const [],
  });

  factory PrincipalTermination.fromMap(String id, Map<String, dynamic> data) =>
      PrincipalTermination(
        id: id,
        principalUid: data['principalUid'] as String,
        replacementName: data['replacementName'] as String,
        replacementEmail: data['replacementEmail'] as String,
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
