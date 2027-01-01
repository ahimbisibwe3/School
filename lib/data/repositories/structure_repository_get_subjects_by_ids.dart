part of 'structure_repository.dart';

extension StructureRepositoryGetSubjectsByIds on StructureRepository {
  /// Several subjects, each read by its id. A tutor may read only the
  /// subjects they are assigned to, and only one at a time (the rules refuse a
  /// list), so this never queries the collection. Subjects that no longer
  /// exist are simply missing.
  Future<Map<String, Subject>> getSubjectsByIds(Iterable<String> ids) async {
    final unique = ids.toSet().toList();
    final docs = await Future.wait(unique.map((id) => _subjects.doc(id).get()));
    final found = <String, Subject>{};
    for (final d in docs) {
      if (d.exists) found[d.id] = Subject.fromFirestore(d);
    }
    return found;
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
