part of 'fee_repository.dart';

/// Keeps `fee_status`, the amount-free summary the Registrar reads, in step
/// with the fee records. It is written after each fee change, not inside it,
/// so a failure here never blocks a payment; [reconcileStatuses] repairs it.
extension FeeStatusSync on FeeRepository {
  CollectionReference<Map<String, dynamic>> get _statusDocs =>
      _firestore.collection('fee_status');

  /// `Y1S2` for year 1, semester 2.
  static String semesterKey(int year, int semester) => 'Y${year}S$semester';

  /// The payment code in a record id like `PN12345_Y1S2`.
  static String paymentOfFeeId(String feeId) {
    final cut = feeId.lastIndexOf('_Y');
    return cut < 0 ? feeId : feeId.substring(0, cut);
  }

  /// The summary of each person among [records]: doc id (bio key of the
  /// admission number, else the payment code) and statuses.
  static Map<String, FeeSummary> summaries(List<StudentFee> records) {
    final statuses = <String, Map<String, String>>{};
    for (final fee in records) {
      final key = fee.admissionNumber.isNotEmpty
          ? AdmissionNumber.bioKey(fee.admissionNumber)
          : fee.paymentNumber;
      (statuses[key] ??= {})[semesterKey(fee.year, fee.semester)] =
          fee.status.name;
    }
    return {
      for (final key in statuses.keys)
        key: FeeSummary(statuses: statuses[key]!),
    };
  }

  Map<String, dynamic> _summaryDoc(FeeSummary s) => {
        'statuses': s.statuses,
        ..._stamp(),
      };

  /// The summaries by doc id, for the Registrar's badge.
  Stream<Map<String, FeeSummary>> watchStatusSummaries() =>
      _statusDocs.snapshots().map(
            (snap) => {
              for (final doc in snap.docs)
                doc.id: FeeSummary.fromMap(doc.data()),
            },
          );

  /// Rewrites the summary of one payment code. Best effort.
  Future<void> syncStatus(String paymentNumber) async {
    try {
      final records = await _fetch(
        _fees.where('paymentNumber', isEqualTo: paymentNumber),
      );
      final batch = _firestore.batch();
      summaries(records).forEach((key, summary) {
        batch.set(_statusDocs.doc(key), _summaryDoc(summary));
      });
      await batch.commit();
    } on AppFailure {
      // The reconcile on the Student fees screen repairs it later.
    } on FirebaseException {
      // Same.
    }
  }

  /// Writes any summary that is missing or differs from [all]. Run when the
  /// Bursar opens the student list.
  Future<void> reconcileStatuses(List<StudentFee> all) async {
    try {
      final want = summaries(all);
      final have = {
        for (final doc in (await _statusDocs.get()).docs)
          doc.id: FeeSummary.fromMap(doc.data()),
      };
      final stale = [
        for (final e in want.entries)
          if (have[e.key] == null || !have[e.key]!.sameAs(e.value)) e.key,
      ];
      for (var i = 0; i < stale.length; i += 20) {
        final batch = _firestore.batch();
        for (final key in stale.skip(i).take(20)) {
          batch.set(_statusDocs.doc(key), _summaryDoc(want[key]!));
        }
        await batch.commit();
      }
    } on FirebaseException {
      // Best effort; the next visit tries again.
    }
  }
}
