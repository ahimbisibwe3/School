part of 'staff_application_repository.dart';

extension StaffApplicationApprove on StaffApplicationRepository {
  /// Creates the staff record and removes the application in one batch. The
  /// name and email stay as given; [position] may be corrected.
  Future<void> approve({
    required StaffApplication application,
    required String position,
    required List<StaffRole> roles,
    bool addToList = false,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final title = position.trim();
    if (title.length < 2 || title.length > 60) {
      throw const StaffManagementFailure('Enter a position (2 to 60 letters).');
    }
    if (StaffApplication.isSeniorTitle(title)) {
      throw const StaffManagementFailure(
        'That position cannot be given here. The Principal adds it.',
      );
    }
    final unique = roles.toSet().toList();
    if (unique.length > StaffRole.maxPerPerson) {
      throw const StaffManagementFailure(
        'A person can hold only one role.',
      );
    }
    if (!application.verified) {
      throw const StaffManagementFailure(
        'This person has not confirmed their email yet.',
      );
    }
    await const VerificationGate().holdLazy(
      PendingType.applicationApprove,
      target: application.id,
      summary: () async => 'Approve ${application.name} as ${position.trim()}',
      payload: () => {
      'id': application.id,
      'name': application.name,
      'email': application.email,
      'phone': application.phone,
      'verified': application.verified,
      'position': position.trim(),
      'roles': [for (final r in roles) r.id],
      'addToList': addToList,
    },
    );
    try {
      final batch = _firestore.batch()
        ..set(_firestore.collection('staff').doc(application.id), {
          'name': application.name,
          'email': application.email,
          if (application.phone.trim().isNotEmpty)
            'phone': application.phone.trim(),
          'role': 'staffMember',
          'position': title,
          if (unique.isNotEmpty) 'roles': [for (final r in unique) r.id],
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': uid,
        })
        ..delete(_ref(application.id));
      await batch.commit();
    } catch (e) {
      throw _mapError(e);
    }
  }
}
