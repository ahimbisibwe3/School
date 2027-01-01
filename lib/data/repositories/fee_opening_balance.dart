part of 'fee_repository.dart';

extension FeeOpeningBalance on FeeRepository {
  /// The tuition promised in the admission letter of a new student, or null.
  Future<int?> letterTuitionFor(String admissionNumber) async {
    final key = admissionNumber.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '-');
    try {
      final doc = await _firestore.collection('letter_tuition').doc(key).get();
      return (doc.data()?['tuition'] as num?)?.toInt();
    } on FirebaseException {
      return null; // Only a warning depends on it.
    }
  }

  /// What the circulars show as still behind in tuition for this student, from
  /// the newest circular that has an entry for them; 0 when none does.
  Future<int> openingBalanceFor(String paymentNumber) async {
    final code = StudentFee.normalizeNumber(paymentNumber);
    try {
      final circulars = await _firestore.collection('circulars').get();
      final months = [for (final d in circulars.docs) d.id]
        ..sort((a, b) => b.compareTo(a));
      for (final month in months) {
        final doc = await _firestore
            .collection('circular_balances')
            .doc(CarriedBalance.idFor(month, code))
            .get();
        if (doc.exists) return (doc.data()!['tuitionBehind'] as num?)?.toInt() ?? 0;
        // Given this circular with nothing behind: older figures are stale.
        final given = await _firestore
            .collection('circular_issued')
            .doc(CarriedBalance.idFor(month, code))
            .get();
        if (given.exists) return 0;
      }
      return 0;
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the balance from the circular. Check your connection '
        'and try again.',
      );
    }
  }
}
