part of 'staff_application_repository.dart';

extension StaffApplicationDecisions on StaffApplicationRepository {
  /// Marks the application rejected, with a reason the applicant can read.
  Future<void> reject(String id, String reason) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final text = reason.trim();
    if (text.length < 2 || text.length > 200) {
      throw const StaffManagementFailure(
        'Give a short reason (2 to 200 characters).',
      );
    }
    await const VerificationGate().holdLazy(
      PendingType.applicationReject,
      target: id,
      summary: () async => 
        'Reject ${await recordLabel('staff_applications/$id')}',
      payload: () => {'id': id, 'reason': reason.trim()},
    );
    try {
      await _ref(id).update({
        'status': 'rejected',
        'rejectionReason': text,
        'decidedBy': uid,
        'decidedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// The applicant corrects a rejected application and applies again.
  Future<void> reapply(
    String uid, {
    required String name,
    required String phone,
    required String position,
    required String description,
    required bool isOther,
  }) async {
    await ConnectivityGuard.requireOnline();
    if (StaffApplication.isSeniorTitle(position)) {
      throw const StaffManagementFailure(
        'That position cannot be applied for. The Principal adds it.',
      );
    }
    try {
      await _ref(uid).update({
        'name': name.trim(),
        'phone': phone.trim(),
        'position': position.trim(),
        'description': description.trim(),
        'isOther': isOther,
        'status': 'pending',
      });
      unawaited(announceApproval('application', uid));
    } catch (e) {
      throw _mapError(e);
    }
  }
}
