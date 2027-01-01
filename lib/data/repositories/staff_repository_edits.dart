part of 'staff_repository.dart';

extension StaffEdits on StaffRepository {
  /// Saves the signed-in person's own phone number. The rules let anyone on
  /// the staff change this one field of their own record.
  Future<void> updateOwnPhone(String phone) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final error = validatePhone(phone);
    if (error != null) throw StaffManagementFailure(error);
    try {
      await _staff.doc(uid).update({
        'phone': phone.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
  }

  /// A custom-position staff member resigns from their own record. The rules
  /// allow it only for a staffMember, only to `terminated` with reason
  /// `resigned`, and change nothing else.
  Future<void> resignSelf() async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _staff.doc(uid).update({
        'status': 'terminated',
        'terminatedAt': FieldValue.serverTimestamp(),
        'terminatedBy': uid,
        'terminationReason': 'resigned',
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
  }

  /// Sets exactly [roles]; rules limit who and what.
  Future<void> setRoles({
    required String staffId,
    required List<StaffRole> roles,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final unique = roles.toSet().toList();
    if (unique.length > StaffRole.maxPerPerson) {
      throw const StaffManagementFailure(
        'A person can hold only one role.',
      );
    }
    await const VerificationGate().holdLazy(
      PendingType.staffRoles,
      target: staffId,
      summary: () async => 'Roles of ${await recordLabel('staff/$staffId')}',
      payload: () => {
      'staffId': staffId,
      'roles': [for (final r in roles) r.id],
    },
    );
    try {
      await _staff.doc(staffId).update({
        'roles': [for (final r in unique) r.id],
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
  }

  /// A Director corrects their own name.
  Future<void> updateOwnName(String name) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _staff.doc(uid).update({
        'name': name.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    } catch (e) {
      throw _mapWriteError(e);
    }
  }
}
