part of 'staff_repository.dart';

extension StaffManagement on StaffRepository {
  /// Sends (or re-sends) the set-your-password email to a staff member.
  Future<void> resendInvite(String email) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _auth.sendPasswordResetEmail(
        email: email,
        actionCodeSettings: authActionSettings(invite: true),
      );
    } on FirebaseAuthException catch (e) {
      throw StaffManagementFailure(
        'The invite email could not be sent (${e.message ?? e.code}).',
      );
    }
  }

  /// Suspend or reactivate others (see rules).
  Future<void> setStatus({
    required String staffId,
    required StaffStatus status,
  }) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.staffStatus,
      target: staffId,
      summary: () async => 
        '${status == StaffStatus.suspended ? 'Suspend' : 'Reactivate'} '
        '${await recordLabel('staff/$staffId')}',
      payload: () => {'staffId': staffId, 'status': status.name},
    );
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _staff.doc(staffId).update({
        'status': status.name,
        if (status == StaffStatus.suspended)
          'suspendedRank': await suspensionRank(_firestore, uid),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
    if (status == StaffStatus.suspended) {
      unawaited(_tellDirectorsOfSuspension(uid, staffId));
    }
  }

  /// When the Principal or the Deputy suspends someone, every Director gets a
  /// notice. Best effort: the suspension itself is already saved. The Worker
  /// reads the record, so it only tells them of a real suspension.
  Future<void> _tellDirectorsOfSuspension(String callerUid, String staffId) async {
    final api = NotificationApi();
    try {
      final me = await _staff.doc(callerUid).get();
      final role = me.data()?['role'];
      if (role != 'principal' && role != 'deputyPrincipal') return;
      await api.directorEvent(event: 'staff_suspended', proposalId: staffId);
    } catch (_) {
      // The suspension still shows on the Directors' screens.
    } finally {
      api.close();
    }
  }
}
