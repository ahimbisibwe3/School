part of 'staff_termination_repository.dart';

extension StaffTerminationRepositoryDecide on StaffTerminationRepository {
  Future<void> approve(String proposalId) => _guard(() => _proposals
      .doc(proposalId)
      .update({
        'approvals': FieldValue.arrayUnion([_uid]),
      }));

  Future<void> cancel(String proposalId) =>
      _guard(() => _proposals.doc(proposalId).update({
            'state': 'cancelled',
            'closedAt': FieldValue.serverTimestamp(),
          }));

  /// Terminates the person and closes the proposal in one batch. A Director
  /// also leaves the roster.
  Future<void> execute(StaffTermination proposal) => _guard(() async {
        final me = _uid;
        await PrincipalActionRepository(firestore: _firestore, auth: _auth)
            .syncRoster();
        final batch = _firestore.batch()
          ..update(_staff.doc(proposal.staffUid), {
            'status': 'terminated',
            'terminatedAt': FieldValue.serverTimestamp(),
            'terminatedBy': me,
            'terminationReason': proposal.reason.name,
            if (proposal.note.isNotEmpty) 'terminationNote': proposal.note,
            'terminationProposal': proposal.id,
            'updatedAt': FieldValue.serverTimestamp(),
            'updatedBy': me,
          })
          ..update(_proposals.doc(proposal.id), {
            'state': 'executed',
            'closedAt': FieldValue.serverTimestamp(),
          });
        if (proposal.isDirector) {
          batch.update(_roster, {
            'uids': FieldValue.arrayRemove([proposal.staffUid]),
          });
        }
        await batch.commit();
      });
}
