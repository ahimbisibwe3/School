part of 'uhpab_publish_repository.dart';

extension UhpabPublishRepositoryPublishStudentPublishStudent on UhpabPublishRepository {
  /// One student in one batch: missed papers added, sittings published, marks
  /// made visible, the status changed and every change logged.
  Future<void> _publishStudent(
    PublishOutcome o,
    String semesterKey,
    String uid,
  ) {
    final s = o.student;
    final batch = _firestore.batch();
    final stamp = {'updatedBy': uid, 'updatedAt': FieldValue.serverTimestamp()};
    for (final m in o.missed) {
      batch.set(_sittings(s.personId).doc(m.id), {
        'personId': s.personId,
        'admissionNumber': s.admissionNumber,
        ...m.toMap(),
        ...stamp,
      });
    }
    for (final a in o.toPublish) {
      batch.update(_sittings(s.personId).doc(a.id), {
        'published': true,
        ...stamp,
      });
      if (a.mark != null) _publishMark(batch, s.admissionNumber, a, uid);
    }
    if (o.change.status != null) {
      final terminated = o.change == PublishChange.termination;
      batch.update(_firestore.collection('students').doc(s.id), {
        // A terminated course goes to the archive, keeping why, when and by
        // whom.
        'status': terminated ? StudentStatus.archived.name : o.change.status!.name,
        if (terminated)
          ...StudentRecord.archiveFields(
            uid: uid,
            reason: o.reason ?? 'Course terminated at publishing.',
            from: StudentStatus.courseTerminated,
          ),
      });
    }
    for (final entry in o.logEntries(semesterKey)) {
      batch.set(_firestore.collection('lifecycle_log').doc(), {
        ...entry.toMap(),
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  /// Makes the paper's mark visible to the student, leaving other marks alone.
  void _publishMark(
    WriteBatch batch,
    String admissionNumber,
    UhpabAttempt a,
    String uid,
  ) {
    final unit = UhpabUnit(
      subjectId: a.subjectId,
      subjectName: a.subjectName,
      year: a.year,
      semester: a.semester,
      mark: a.mark!,
      published: true,
    );
    batch.set(
      _results(admissionNumber),
      {
        'admissionNumber': admissionNumber,
        'units': {a.subjectId: unit.toMap()},
        // What the student sees: only those who may publish can add to this list.
        'publishedUnits': FieldValue.arrayUnion([a.subjectId]),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(
        mergeFields: [
          'admissionNumber',
          FieldPath(['units', a.subjectId]),
          'publishedUnits',
          'updatedBy',
          'updatedAt',
        ],
      ),
    );
  }
}
