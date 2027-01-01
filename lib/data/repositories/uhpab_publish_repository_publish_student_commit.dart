part of 'uhpab_publish_repository.dart';

extension UhpabPublishRepositoryStudentCommit on UhpabPublishRepository {
  /// Writes one student's missed papers, published marks and missed-paper log
  /// entries in a single batch. Throws what Firestore throws.
  Future<void> _commitStudentMarks(
    StudentRecord student,
    PublishOutcome outcome,
    String semesterKey,
    String uid,
  ) async {
    final batch = _firestore.batch();
    final stamp = {
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    for (final m in outcome.missed) {
      batch.set(_sittings(student.personKey).doc(m.id), {
        'personId': student.personKey,
        'admissionNumber': student.admissionNumber,
        ...m.toMap(),
        ...stamp,
      });
    }
    for (final a in outcome.toPublish) {
      batch.update(_sittings(student.personKey).doc(a.id), {
        'published': true,
        ...stamp,
      });
      if (a.mark != null) {
        _publishMark(batch, student.admissionNumber, a, uid);
      }
    }
    // Only the missed-paper entries are logged: no status change is made.
    for (final entry in outcome.logEntries(semesterKey)) {
      if (entry.kind != LogKind.missed) continue;
      batch.set(_firestore.collection('lifecycle_log').doc(), {
        ...entry.toMap(),
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
