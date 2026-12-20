part of 'structure_repository.dart';

extension StructureRepositoryGetSubjectsByIds on StructureRepository {
  /// Several subjects in as few reads as possible (Firestore allows 30 ids
  /// per query). Subjects that no longer exist are simply missing.
  Future<Map<String, Subject>> getSubjectsByIds(Iterable<String> ids) async {
    final unique = ids.toSet().toList();
    final found = <String, Subject>{};
    for (var i = 0; i < unique.length; i += 30) {
      final chunk = unique.skip(i).take(30).toList();
      final snap = await _subjects
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final d in snap.docs) {
        found[d.id] = Subject.fromFirestore(d);
      }
    }
    return found;
  }

  Future<Subject?> getSubjectById(String subjectId) async {
    final doc = await _subjects.doc(subjectId).get();
    if (!doc.exists) return null;
    return Subject.fromFirestore(doc);
  }

  /// Adds catalogue units in one write; pass only missing ones.
  Future<void> addStandardSubjects({
    required ProgramType programType,
    required int year,
    required int semester,
    required Map<CourseUnit, String> units,
  }) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().hold(
      PendingType.subjectUnits,
      target: programType.name,
      summary: 'Add subjects: ${units.values.join(', ')}',
      payload: () => {
        'programType': programType.name,
        'year': year,
        'semester': semester,
        'units': {for (final e in units.entries) e.key.code: e.value},
      },
    );
    final batch = _firestore.batch();
    units.forEach((unit, name) {
      batch.set(
        _subjects.doc(standardSubjectId(programType, unit)),
        Subject(
          id: '',
          name: name,
          programType: programType,
          year: year,
          semester: semester,
          createdAt: DateTime.now(),
        ).toFirestore(),
      );
    });
    await batch.commit();
  }

  /// Content and tutor assignments stay with the subject.
  Future<void> renameSubject(String subjectId, String name) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.subjectRename,
      target: subjectId,
      summary: () async => 'Rename the subject '
          '"${await recordLabel('subjects/$subjectId')}" to "$name"',
      payload: () => {'subjectId': subjectId, 'name': name},
    );
    await _subjects.doc(subjectId).update({'name': name});
  }
}
