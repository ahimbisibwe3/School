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
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
  }

  /// Edit name and position only (see rules).
  Future<void> updateDetails({
    required String staffId,
    required String name,
    String? position,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final cleanName = name.trim();
    if (cleanName.length < 2 || cleanName.length > 100) {
      throw const StaffManagementFailure(
        'Enter the full name (2 to 100 characters).',
      );
    }
    final title = position?.trim();
    if (title != null && (title.length < 2 || title.length > 60)) {
      throw const StaffManagementFailure('Choose a position.');
    }
    await const VerificationGate().holdLazy(
      PendingType.staffDetails,
      target: staffId,
      summary: () async => 'Edit ${await recordLabel('staff/$staffId')}',
      payload: () => {
      'staffId': staffId,
      'name': name,
      'position': position,
    },
    );
    try {
      await _staff.doc(staffId).update({
        'name': cleanName,
        if (title != null) 'position': title,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
  }
}
