part of 'fee_repository.dart';

extension FeeReads on FeeRepository {
  /// The latest records, straight from the server.
  Future<List<StudentFee>> recordsFor(String paymentNumber) => _fetch(
        _fees.where('paymentNumber', isEqualTo: paymentNumber),
      );

  /// Newest first. Bursar and Principal level.
  Future<List<StudentFee>> recordsForStudent(String admissionNumber) async => (await _fetch(
        _fees.where('admissionNumber', isEqualTo: AdmissionNumber.normalize(admissionNumber)),
      ))
        ..sort((a, b) => b.id.compareTo(a.id));

  /// Every record of one class: a programme, year and semester.
  ///
  /// A terminated student's records are left out, so a class-wide change (a
  /// new tuition, a published circular) does not rewrite their history.
  Future<List<StudentFee>> classRecords(
    ProgramType programType,
    int year,
    int semester,
  ) async {
    final records = await _fetch(
      _fees
          .where('programType', isEqualTo: programType.name)
          .where('year', isEqualTo: year)
          .where('semester', isEqualTo: semester),
    );
    try {
      final left = FeeRepository._leftNumbers(await _firestore
          .collection('students')
          .where('status', isEqualTo: 'archived')
          .get());
      return FeeRepository.withoutLeft(records, left);
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the records. Connect to the internet once and '
        'try again.',
      );
    }
  }

  Future<List<StudentFee>> _fetch(Query<Map<String, dynamic>> query) async {
    try {
      // Live when online; the saved copy when offline.
      final found = await query.get();
      return found.docs.map(StudentFee.fromFirestore).toList();
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the records. Connect to the internet once and '
        'try again.',
      );
    }
  }
}
