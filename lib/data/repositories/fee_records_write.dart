part of 'fee_repository.dart';

extension FeeRecordsWrite on FeeRepository {
  /// Opens a student's record for a semester, with nothing paid yet.
  Future<String> create({
    required String paymentNumber,
    required String admissionNumber,
    required String name,
    required ProgramType programType,
    required int year,
    required int semester,
    required int tuition,
    int broughtForward = 0,
  }) async {
    await ConnectivityGuard.requireOnline();
    final normalized = AdmissionNumber.normalize(admissionNumber);
    final number = StudentFee.normalizeNumber(paymentNumber);
    final ref = _fees.doc(StudentFee.idFor(number, year, semester));
    final numberRef = _numbers.doc(number);
    final existing = await numberFor(normalized);
    if (existing != null && existing != number) {
      throw FeeFailure('This student already has payment number $existing.');
    }
    await FeeRepository._gate.hold(
      PendingType.feeCreate,
      target: 'student_fees/${ref.id}',
      summary: 'Fee record for ${name.trim()}, year $year semester $semester',
      payload: () => {
        'paymentNumber': number,
        'admissionNumber': normalized,
        'name': name.trim(),
        'programType': programType.name,
        'year': year,
        'semester': semester,
        'tuition': tuition,
        'broughtForward': broughtForward,
      },
    );
    await _run(() => _firestore.runTransaction((tx) async {
          final owner = await tx.get(numberRef);
          if (owner.exists) {
            final ownerNumber = owner.data()!['admissionNumber'] as String;
            if (ownerNumber != normalized) {
              throw FeeFailure(
                ownerNumber.isEmpty
                    ? 'This payment code was opened without an admission number. '
                        'Open that student record and use Add admission number '
                        'first, then add the new semester.'
                    : normalized.isEmpty
                        ? 'This payment code belongs to student '
                            '$ownerNumber. Enter that admission number.'
                        : 'That payment code belongs to another student.',
              );
            }
          }
          // With no admission number to compare, the name is what tells students apart.
          if (owner.exists && normalized.isEmpty) {
            final others = await _fees
                .where('paymentNumber', isEqualTo: number)
                .limit(1)
                .get();
            if (others.docs.isNotEmpty &&
                (others.docs.first.data()['name'] as String).toLowerCase() !=
                    name.trim().toLowerCase()) {
              throw const FeeFailure(
                'That payment code belongs to another student.',
              );
            }
          }
          if ((await tx.get(ref)).exists) throw const FeeRecordExists();
          if (!owner.exists) {
            tx.set(numberRef, {'admissionNumber': normalized, ..._stamp()});
          }
          tx.set(ref, {
            'paymentNumber': number,
            'admissionNumber': normalized,
            'name': name.trim(),
            'programType': programType.name,
            'year': year,
            'semester': semester,
            'tuition': tuition,
            if (broughtForward > 0) 'broughtForward': broughtForward,
            'paid': 0,
            ..._stamp(),
          });
        }));
    await syncStatus(number);
    return ref.id;
  }
}
