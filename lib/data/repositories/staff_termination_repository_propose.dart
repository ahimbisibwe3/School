part of 'staff_termination_repository.dart';

extension StaffTerminationRepositoryPropose on StaffTerminationRepository {
  /// Leading Director only. [role] is 'registrar', 'bursar' or 'director'.
  Future<String> propose({
    required String staffUid,
    required String role,
    required Termination termination,
  }) =>
      _guard(() async {
        final me = _uid;
        // Every Director must be on the roster so approvals count them.
        await PrincipalActionRepository(firestore: _firestore, auth: _auth)
            .syncRoster();
        final open = await _proposals
            .where('state', isEqualTo: 'open')
            .where('staffUid', isEqualTo: staffUid)
            .get();
        if (open.docs.isNotEmpty) {
          throw const StaffManagementFailure(
            'A termination of this person is already waiting for approval.',
          );
        }
        final ref = await _proposals.add({
          'staffUid': staffUid,
          'role': role,
          'reason': termination.reason.name,
          'note': termination.note,
          'approvals': [me],
          'state': 'open',
          'createdBy': me,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return ref.id;
      });
}
