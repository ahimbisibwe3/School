part of 'staff_repository.dart';

extension StaffDetails on StaffRepository {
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
    if (title != null && StaffApplication.isSeniorTitle(title)) {
      throw const StaffManagementFailure(
        'That position cannot be given here.',
      );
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
