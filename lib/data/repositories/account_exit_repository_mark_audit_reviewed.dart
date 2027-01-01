part of 'account_exit_repository.dart';

extension AccountExitRepositoryMarkAuditReviewed on AccountExitRepository {
  /// Registrar: signs off the audit of a departed tutor's work.
  /// The Registrar's, or an assistant's (it waits for approval while Auto-verify
  /// is off).
  Future<void> markAuditReviewed(String tutorId, String note) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.tutorAudit,
      target: tutorId,
      summary: () async =>
          'Sign off the audit of ${await recordLabel(_tutorPath(tutorId))}',
      payload: () => {'tutorId': tutorId, 'note': note},
    );
    final record = _tutorRecord(tutorId);
    await _run(
      () => record.ref.update({
        'auditReviewedAt': FieldValue.serverTimestamp(),
        'auditReviewedBy': _uid,
        if (note.trim().isNotEmpty) 'auditNote': note.trim(),
      }),
    );
  }

  /// Everything a departed tutor left on record, for the Registrar's audit.
  Future<DepartedWork> loadDepartedWork(String tutorId) async {
    await ConnectivityGuard.requireOnline();
    try {
      final files = await _content
          .where('formerTutorId', isEqualTo: tutorId)
          .get();
      final assignments = await _firestore
          .collection('tutor_assignments')
          .where('tutorId', isEqualTo: tutorId)
          .count()
          .get();
      final reports = await _firestore
          .collection('discipline_reports')
          .where('reportedBy', isEqualTo: tutorId)
          .count()
          .get();
      final posts = await _firestore
          .collection('public_posts')
          .where('authorId', isEqualTo: tutorId)
          .count()
          .get();
      return DepartedWork(
        files: [
          for (final d in files.docs)
            DepartedFile(
              id: d.id,
              name: d.data()['fileName'] as String? ?? 'File',
              subjectId: d.data()['subjectId'] as String? ?? '',
              topic: d.data()['topic'] as String?,
              held: d.data()['heldBySchool'] == true,
            ),
        ],
        assignments: assignments.count ?? 0,
        reports: reports.count ?? 0,
        posts: posts.count ?? 0,
      );
    } on FirebaseException {
      throw const StaffManagementFailure(
        'Could not load this tutor\'s work. Check your connection and try '
        'again.',
      );
    }
  }

  /// Removes the record. The tutor's files stay with the school.
  /// Files are held first, so nothing is left without an owner. One request
  /// covers both steps.
  Future<void> clearTutor(TutorAccount tutor) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.tutorClear,
      target: tutor.id,
      summary: () async => 'Clear the tutor ${tutor.name} from the Archive',
      payload: () => {'tutorId': tutor.id, 'name': tutor.name},
    );
    await _holdFiles(tutor);
    await _run(() => _tutorRecord(tutor.id).ref.delete());
  }

  /// Files waiting for a new tutor.
  Stream<List<ContentItem>> watchHeldFiles() => _content
      .where('heldBySchool', isEqualTo: true)
      .snapshots()
      .map((s) => s.docs.map(ContentItem.fromFirestore).toList()
        ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt)));
}
