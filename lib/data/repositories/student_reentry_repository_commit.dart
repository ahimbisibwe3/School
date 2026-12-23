part of 'student_reentry_repository.dart';

extension _ReentryCommit on StudentReentryRepository {
  /// Writes the new record, number, bio data, closed record and history
  /// together. Returns the new record's ID.
  Future<String> _commitReentry({
    required StudentRecord from,
    required StudentRecord record,
    required Map<String, String>? bio,
    required Object? officialPhoto,
    required ReentryKind kind,
    required String reason,
    required String uid,
  }) async {
    final number = record.admissionNumber;
    final person = from.personKey;
    final setNumber = record.setNumber!;
    final year = record.year;
    final semester = record.semester;
    final created = _students.doc();
    final batch = _firestore.batch();
    batch.set(created, record.toFirestore());
    // The new number is reserved in the same batch (see admission_numbers).
    batch.set(_numberRef(number), {
      'admissionNumber': number,
      'studentId': created.id,
    });
    if (bio != null) {
      batch.set(_bio(number), {
        ...bio,
        if (officialPhoto != null) 'officialPhoto': officialPhoto,
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.update(_students.doc(from.id), {
      'status': StudentStatus.archived.name,
      'movedTo': number,
      'movedToId': created.id,
    });
    batch.set(_events(person).doc(), {
      ...MovementEntry(
        kind: kind == ReentryKind.pushback
            ? MovementKind.pushback
            : MovementKind.returnFromLeave,
        personId: person,
        studentName: from.name,
        fromNumber: from.admissionNumber,
        toNumber: number,
        fromSet: from.setNumber,
        toSet: setNumber,
        toYear: year,
        toSemester: semester,
        reason: reason,
      ).toMap(),
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return created.id;
  }
}
