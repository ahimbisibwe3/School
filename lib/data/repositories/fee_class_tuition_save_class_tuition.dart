part of 'fee_repository.dart';

extension FeeClassTuitionSaveClassTuition on FeeRepository {
  /// Class tuition; students change only via [setClassTuition]. [lines] and
  /// [requirements], when given, replace the saved ones; what is not given is
  /// kept as it was.
  Future<void> saveClassTuition(
    ProgramType programType,
    int year,
    int semester,
    int tuition, {
    List<FeeLine>? lines,
    List<CircularRequirement>? requirements,
  }) async {
    await ConnectivityGuard.requireOnline();
    await FeeRepository._gate.hold(
      PendingType.classTuitionSave,
      target: 'class_tuition/${programType.name}_Y${year}S$semester',
      summary: 'Set tuition for ${programType.name} Year $year '
          'Semester $semester to $tuition',
      payload: () => {
        'programType': programType.name,
        'year': year,
        'semester': semester,
        'tuition': tuition,
        if (lines != null) 'lines': [for (final l in lines) l.toMap()],
        if (requirements != null)
          'requirements': [for (final r in requirements) r.toMap()],
      },
    );
    await _run(() async {
        final ref = _classTuition(programType, year, semester);
        final before = await savedClassSetup(programType, year, semester);
        final after = ClassSetup(
          tuition: tuition,
          lines: lines ?? before?.lines ?? const [],
          requirements: requirements ?? before?.requirements ?? const [],
          autoConfirm: before?.autoConfirm ?? false,
          newStudentItems: before?.newStudentItems ?? const [],
        );
        final batch = _firestore.batch();
        batch.set(
            ref,
            {
              'programType': programType.name,
              'year': year,
              'semester': semester,
              'tuition': tuition,
              if (lines != null) 'lines': [for (final l in lines) l.toMap()],
              if (requirements != null)
                'requirements': [for (final r in requirements) r.toMap()],
              ..._stamp(),
            },
            SetOptions(merge: true));
        _logChange(batch, ref, before, after, await _signerName());
        await batch.commit();
    });
  }

  /// Sets the same tuition on all of [records], logging each change. Payments
  /// are not touched. Records already at [tuition] are skipped.
  Future<void> setClassTuition(
    List<StudentFee> records,
    int tuition, {
    String reason = '',
  }) =>
      _run(() async {
        final why = FeeRepository._reasonOrDefault(reason, 'Class tuition set');
        final changing = records.where((r) => r.tuition != tuition).toList();
        // Rules may look at only so many documents per batch, and each record
        // needs its log entry, so a batch holds a few students.
        const perBatch = 4;
        const parallel = 5;
        final batches = <List<StudentFee>>[
          for (var i = 0; i < changing.length; i += perBatch)
            changing.skip(i).take(perBatch).toList(),
        ];
        for (var i = 0; i < batches.length; i += parallel) {
          await Future.wait([
            for (final group in batches.skip(i).take(parallel))
              _commitTuition(group, tuition, why),
          ]);
        }
        for (final number in {for (final r in changing) r.paymentNumber}) {
          await syncStatus(number);
        }
      });
}
