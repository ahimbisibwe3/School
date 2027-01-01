part of 'student_reentry_repository.dart';

extension StudentReentryRepositoryLeave on StudentReentryRepository {
  /// A transfer out or a termination by the Registrar (or an assistant, whose
  /// change waits for approval while his Auto-verify is off): the status change and
  /// its line in the movement history, in one batch, so neither is ever
  /// written without the other. A transfer out needs [transferLetter], the
  /// UHPAB letter reference (the rules refuse it without). A termination takes
  /// the Registrar's typed [terminationReason], kept on the archived record.
  Future<void> leave({
    required StudentRecord student,
    required StudentStatus status,
    String? transferLetter,
    String? terminationReason,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final entry = MovementEntry.leaving(
      status: status,
      personId: student.personKey,
      studentName: student.name,
      fromNumber: student.admissionNumber,
      fromSet: student.setNumber,
      transferLetter: transferLetter,
      terminationReason: terminationReason,
    );
    if (entry == null) {
      throw const UnknownFailure(
        'Only a transfer out or a termination goes into the movement history.',
      );
    }
    await holdStatusChange(
      studentId: student.id,
      status: status,
      transferLetter: transferLetter,
      terminationReason: terminationReason,
    );
    try {
      final batch = _firestore.batch();
      final terminated = status == StudentStatus.courseTerminated;
      batch.update(_students.doc(student.id), {
        // A terminated course goes to the archive, keeping why, when and by
        // whom.
        'status': terminated ? StudentStatus.archived.name : status.name,
        if (terminated)
          ...StudentRecord.archiveFields(
            uid: uid,
            reason: entry.reason,
            from: StudentStatus.courseTerminated,
          ),
        'transferLetter': status == StudentStatus.transferredOut &&
                transferLetter != null
            ? transferLetter
            : FieldValue.delete(),
        // Leave details belong to the on-leave status alone.
        'leaveReason': FieldValue.delete(),
        'leaveSemesters': FieldValue.delete(),
      });
      batch.set(_events(student.personKey).doc(), {
        ...entry.toMap(),
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not change the status. Check your connection and permissions.',
      );
    }
  }

  /// Every movement of one person, oldest first.
  Future<List<MovementEntry>> movementsOf(String personId) async {
    try {
      final snap = await _events(personId).get();
      final rows = [
        for (final d in snap.docs)
          (
            at: (d.data()['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0),
            entry: MovementEntry.fromMap(d.data()),
          ),
      ]..sort((a, b) => a.at.compareTo(b.at));
      return [
        for (final r in rows)
          if (r.entry != null) r.entry!,
      ];
    } on FirebaseException {
      throw const UnknownFailure('Could not load the movement history.');
    }
  }
}
