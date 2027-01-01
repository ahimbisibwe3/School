part of 'leadership_repository.dart';

extension LeadershipRepositoryProposeReplacement on LeadershipRepository {
  /// Returns the id of the new proposal.
  Future<String> proposeReplacement({
    required String leaderUid,
    required String candidateUid,
    required String note,
  }) =>
      _guard(() async {
        final ref = await _proposals.add({
          'leaderUid': leaderUid,
          'candidateUid': candidateUid,
          'note': note.trim(),
          'approvals': [_uid],
          'state': 'open',
          'createdBy': _uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return ref.id;
      });

  Future<void> approve(String proposalId) =>
      _guard(() => _proposals.doc(proposalId).update({
            'approvals': FieldValue.arrayUnion([_uid]),
          }));

  Future<void> cancel(String proposalId) =>
      _guard(() => _proposals.doc(proposalId).update({
            'state': 'cancelled',
            'closedAt': FieldValue.serverTimestamp(),
          }));

  /// Moves "leading" to the proposed Director once all others have approved.
  Future<void> execute(LeaderReplacement proposal) => _guard(() async {
        Map<String, dynamic> change(bool leading) => _stamp({
              'leading': leading,
              'replacementProposal': proposal.id,
            });
        final batch = _firestore.batch()
          ..update(_staff.doc(proposal.leaderUid), change(false))
          ..update(_staff.doc(proposal.candidateUid), change(true))
          ..update(_proposals.doc(proposal.id), {
            'state': 'executed',
            'closedAt': FieldValue.serverTimestamp(),
          });
        await batch.commit();
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      return await action();
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw StaffManagementFailure(
        e.code == 'permission-denied'
            ? 'You are not allowed to do that.'
            : 'Could not reach the school server. Please try again.',
      );
    }
  }
}
