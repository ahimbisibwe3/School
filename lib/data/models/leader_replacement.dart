/// An open proposal to replace a Leading Director whose account is lost.
class LeaderReplacement {
  final String id;
  final String leaderUid;
  final String candidateUid;
  final String note;
  final String createdBy;
  final List<String> approvals;

  /// The limit on the note. The rules check the same.
  static const int maxNote = 500;

  const LeaderReplacement({
    required this.id,
    required this.leaderUid,
    required this.candidateUid,
    required this.createdBy,
    this.note = '',
    this.approvals = const [],
  });

  factory LeaderReplacement.fromMap(String id, Map<String, dynamic> data) =>
      LeaderReplacement(
        id: id,
        leaderUid: data['leaderUid'] as String,
        candidateUid: data['candidateUid'] as String,
        createdBy: data['createdBy'] as String,
        note: data['note'] as String? ?? '',
        approvals: List<String>.from(data['approvals'] as List? ?? const []),
      );

  /// Every Director on the roster except the old leader must approve.
  List<String> approversIn(List<String> roster) =>
      [for (final uid in roster) if (uid != leaderUid) uid];

  int approvedBy(List<String> roster) =>
      approversIn(roster).where(approvals.contains).length;

  bool isApproved(List<String> roster) {
    final needed = approversIn(roster);
    return needed.isNotEmpty && needed.every(approvals.contains);
  }
}
