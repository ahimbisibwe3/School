part of 'fee_repository.dart';

extension FeeClassTuitionSaveClassSetup on FeeRepository {
  /// Saves a class's fee lines, requirements and auto-confirm. The tuition is
  /// the sum of the lines. Students change only via [setClassTuition].
  Future<void> saveClassSetup(
    ProgramType programType,
    int year,
    int semester,
    ClassSetup setup,
  ) async {
    await ConnectivityGuard.requireOnline();
    final problem = ClassSetup.problem(
        setup.lines, [...setup.requirements, ...setup.newStudentItems]);
    if (problem != null) throw FeeFailure(problem);
    // A Bursar assistant's save waits for the Bursar while Auto-verify is off.
    await FeeRepository._gate.hold(
      PendingType.classSetupSave,
      target: 'class_tuition/${programType.name}_Y${year}S$semester',
      summary: 'Save fees and requirements for ${programType.name} '
          'Year $year Semester $semester',
      payload: () => {
        'programType': programType.name,
        'year': year,
        'semester': semester,
        'lines': [for (final l in setup.lines) l.toMap()],
        'requirements': [for (final r in setup.requirements) r.toMap()],
        'autoConfirm': setup.autoConfirm,
        'newStudentItems': [for (final r in setup.newStudentItems) r.toMap()],
      },
    );
    await _run(() async {
        final ref = _classTuition(programType, year, semester);
        final before = await savedClassSetup(programType, year, semester);
        final after = ClassSetup(
          tuition: ClassSetup.sum(setup.lines),
          lines: setup.lines,
          requirements: setup.requirements,
          autoConfirm: setup.autoConfirm,
          newStudentItems: setup.newStudentItems,
        );
        // The save and its history entry go together or not at all.
        final batch = _firestore.batch();
        batch.set(ref, {
          'programType': programType.name,
          'year': year,
          'semester': semester,
          'tuition': after.tuition,
          'lines': [for (final l in after.lines) l.toMap()],
          'requirements': [for (final r in after.requirements) r.toMap()],
          'autoConfirm': after.autoConfirm,
          'newStudentItems': [for (final r in after.newStudentItems) r.toMap()],
          ..._stamp(),
        });
        _logChange(batch, ref, before, after, await _signerName());
        await batch.commit();
    });
  }

  /// Adds a history entry for [before] becoming [after] to [batch], unless
  /// nothing changed.
  void _logChange(
    WriteBatch batch,
    DocumentReference<Map<String, dynamic>> ref,
    ClassSetup? before,
    ClassSetup after,
    String by,
  ) {
    if (before != null && ClassTuitionChange.describe(before, after).isEmpty) {
      return;
    }
    batch.set(ref.collection('changes').doc(), {
      'before': before == null ? null : ClassTuitionChange.snapshot(before),
      'after': ClassTuitionChange.snapshot(after),
      'changedBy': _uid,
      'changedByName': by,
      'changedAt': FieldValue.serverTimestamp(),
    });
  }
}
