part of 'principal_action_repository.dart';

extension PrincipalActionRepositoryApprove on PrincipalActionRepository {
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

  /// Terminates the Principal and creates the replacement in one batch, then
  /// emails the replacement. Returns false if only the email failed.
  Future<bool> execute(PrincipalTermination proposal) => _guard(() async {
        final me = _uid;
        await syncRoster();
        final app = await _secondaryApp();
        final auth = FirebaseAuth.instanceFor(app: app);
        try {
          final User user;
          try {
            user = (await auth.createUserWithEmailAndPassword(
              email: proposal.replacementEmail,
              password: _randomPassword(),
            ))
                .user!;
          } on FirebaseAuthException catch (e) {
            throw StaffManagementFailure(
              e.code == 'email-already-in-use'
                  ? 'The replacement email already has an account. Cancel and '
                      'propose again with a different email.'
                  : e.message ?? 'Could not create the account.',
            );
          }
          try {
            final batch = _firestore.batch();
            batch.update(_staff.doc(proposal.principalUid), {
              'status': 'terminated',
              'terminatedAt': FieldValue.serverTimestamp(),
              'terminatedBy': me,
              'terminationReason': proposal.reason.name,
              if (proposal.note.isNotEmpty) 'terminationNote': proposal.note,
              'terminationProposal': proposal.id,
              'updatedAt': FieldValue.serverTimestamp(),
              'updatedBy': me,
            });
            batch.set(_staff.doc(user.uid), {
              'name': proposal.replacementName,
              'email': proposal.replacementEmail,
              'role': 'principal',
              'status': 'active',
              'createdAt': FieldValue.serverTimestamp(),
              'createdBy': me,
            });
            batch.update(_proposals.doc(proposal.id), {
              'state': 'executed',
              'closedAt': FieldValue.serverTimestamp(),
              'newPrincipalUid': user.uid,
            });
            await batch.commit();
          } catch (_) {
            // Nothing was written: remove the login so the email is free.
            await user.delete().catchError((_) {});
            rethrow;
          }
          try {
            await auth.sendPasswordResetEmail(
              email: proposal.replacementEmail,
              actionCodeSettings: authActionSettings(invite: true),
            );
            return true;
          } on FirebaseAuthException {
            return false;
          }
        } finally {
          await auth.signOut();
        }
      });

  String _randomPassword() {
    final random = Random.secure();
    return base64UrlEncode(List<int>.generate(24, (_) => random.nextInt(256)));
  }
}
