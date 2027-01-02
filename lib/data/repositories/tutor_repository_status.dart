part of 'tutor_repository.dart';

extension TutorRepositoryStatus on TutorRepository {
  /// Suspend or reactivate; terminate via AccountExitRepository. A tutor is a
  /// staff member, so this changes the staff record.
  Future<void> updateTutorStatus({
    required String tutorId,
    required AccountStatus status,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final path = 'staff/$tutorId';
    await const VerificationGate().holdLazy(
      PendingType.tutorStatus,
      target: tutorId,
      summary: () async => 
        '${status == AccountStatus.active ? 'Activate' : 'Suspend'} tutor '
        '${await recordLabel(path)}',
      payload: () => {'tutorId': tutorId, 'status': status.name},
    );
    await const VerificationGate().holdLazy(
      PendingType.tutorSuspend,
      target: tutorId,
      summary: () async =>
          '${status == AccountStatus.active ? 'Activate' : 'Suspend'} tutor '
          '${await recordLabel(path)}',
      payload: () => {'tutorId': tutorId, 'status': status.name},
    );
    await _staff.doc(tutorId).update({
      'status': status.name,
      if (status != AccountStatus.active)
        'suspendedRank': await suspensionRank(_firestore, uid!),
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    });
  }

  /// Resignation; files pass to the school.
  Future<void> selfTerminate(String tutorId) async {
    await ConnectivityGuard.requireOnline();
    var tutor = await getTutorById(tutorId);
    if (tutor == null) {
      // A tutor who moved into staff lives in `staff`.
      final doc = await _firestore.collection('staff').doc(tutorId).get();
      if (!doc.exists) return;
      final staff = StaffAccount.fromFirestore(doc);
      if (!staff.isTutorOnly) return;
      tutor = TutorAccount.fromStaff(staff);
    }
    await AccountExitRepository().resign(tutor);
  }
}
