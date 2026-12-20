part of 'account_exit_repository.dart';

extension AccountExitRepositoryTerminateTutor on AccountExitRepository {
  /// Ends the account, then holds files. The tutor's assignments stay as the
  /// record of what they taught; they have no effect while terminated.
  ///
  /// With [holdFilesNow] false only the account ends: the Leading Director
  /// cannot read the school's files, so the Principal or Deputy holds them
  /// afterwards from the Archive.
  Future<void> terminateTutor(
    TutorAccount tutor,
    TerminationReason reason,
    String note, {
    bool holdFilesNow = true,
  }) async {
    await ConnectivityGuard.requireOnline();
    await _run(
      () => _tutors.doc(tutor.id).update(_termination(reason, note)),
    );
    if (!holdFilesNow) return;
    try {
      await holdFiles(tutor);
    } on AppFailure {
      throw const StaffManagementFailure(
        'The tutor is terminated, but some files could not be moved. '
        'Open the Archive and choose "Hold files".',
      );
    }
  }

  /// Files first, while the account can still change them.
  Future<void> resign(TutorAccount tutor) async {
    await ConnectivityGuard.requireOnline();
    await holdFiles(tutor);
    await _run(
      () => _tutors
          .doc(tutor.id)
          .update(_termination(TerminationReason.resigned, '')),
    );
  }

  /// Holds all unheld files; safe to repeat.
  Future<void> holdFiles(TutorAccount tutor) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.tutorHoldFiles,
      target: tutor.id,
      summary: () async => 'Hold the files of ${tutor.name}',
      payload: () => {'tutorId': tutor.id, 'name': tutor.name},
    );
    await _holdFiles(tutor);
  }

  /// A reinstated tutor starts fresh: the old assignments and the audit
  /// sign-off are cleared, so the Registrar assigns subjects again.
  Future<void> reinstateTutor(String tutorId) => _run(() async {
        final old = await _firestore
            .collection('tutor_assignments')
            .where('tutorId', isEqualTo: tutorId)
            .get();
        final batch = _firestore.batch()
          ..update(_tutors.doc(tutorId), {
            ..._reinstatement(),
            'auditReviewedAt': FieldValue.delete(),
            'auditReviewedBy': FieldValue.delete(),
            'auditNote': FieldValue.delete(),
          });
        for (final a in old.docs) {
          batch.delete(a.reference);
        }
        await batch.commit();
      });
}
