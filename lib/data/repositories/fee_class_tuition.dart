part of 'fee_repository.dart';

extension FeeClassTuition on FeeRepository {
  DocumentReference<Map<String, dynamic>> _classTuition(
    ProgramType programType,
    int year,
    int semester,
  ) =>
      _firestore
          .collection('class_tuition')
          .doc('${programType.name}_Y${year}S$semester');

  /// The tuition saved for a class, or null if none has been.
  Future<int?> savedClassTuition(
    ProgramType programType,
    int year,
    int semester,
  ) async {
    try {
      final saved = await _classTuition(programType, year, semester).get();
      return saved.data()?['tuition'] as int?;
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the saved tuition. Check your connection and try '
        'again.',
      );
    }
  }

  /// Class tuition; students change only via [setClassTuition].
  Future<void> saveClassTuition(
    ProgramType programType,
    int year,
    int semester,
    int tuition,
  ) =>
      _run(
        () => _classTuition(programType, year, semester).set({
          'programType': programType.name,
          'year': year,
          'semester': semester,
          'tuition': tuition,
          ..._stamp(),
        }),
      );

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

  Future<void> _commitTuition(
    List<StudentFee> group,
    int tuition,
    String why,
  ) {
    final batch = _firestore.batch();
    for (final record in group) {
      final feeRef = _fees.doc(record.id);
      final changeRef = feeRef.collection('tuition_changes').doc();
      batch.set(changeRef, _tuitionChange(record.tuition, tuition, why));
      batch.update(feeRef, {
        'tuition': tuition,
        'lastTuitionChangeId': changeRef.id,
        ..._stamp(),
      });
    }
    return batch.commit();
  }
}
