part of 'fee_repository.dart';

extension FeeNumbers on FeeRepository {
  /// The payment number already attached to this student, if any.
  Future<String?> numberFor(String admissionNumber) async {
    if (admissionNumber.trim().isEmpty) return null;
    final found = await _fees
        .where('admissionNumber', isEqualTo: AdmissionNumber.normalize(admissionNumber))
        .limit(1)
        .get();
    return found.docs.isEmpty
        ? null
        : StudentFee.fromFirestore(found.docs.first).paymentNumber;
  }

  /// Attaches a new admission number to all records under a payment number, once.
  Future<void> attachAdmissionNumber(String paymentNumber, String admissionNumber) async {
    await ConnectivityGuard.requireOnline();
    final normalized = AdmissionNumber.normalize(admissionNumber);
    final existing = await numberFor(normalized);
    // Already attached to this very code: nothing left to do.
    if (existing == paymentNumber) return;
    if (existing != null) {
      throw FeeFailure('That admission number already has payment code $existing.');
    }
    await FeeRepository._gate.hold(
      PendingType.feeAttachAdmissionNumber,
      target: 'fee_numbers/$paymentNumber',
      summary: 'Attach $normalized to payment code $paymentNumber',
      payload: () => {'paymentNumber': paymentNumber, 'admissionNumber': normalized},
    );
    await _run(() async {
      final records = await _fees
          .where('paymentNumber', isEqualTo: paymentNumber)
          .get(const GetOptions(source: Source.server));
      final batch = _firestore.batch()
        ..update(_numbers.doc(paymentNumber), {
          'admissionNumber': normalized,
          ..._stamp(),
        });
      for (final doc in records.docs) {
        batch.update(doc.reference, {'admissionNumber': normalized, ..._stamp()});
      }
      await batch.commit();
    });
    await syncStatus(paymentNumber);
  }
}
