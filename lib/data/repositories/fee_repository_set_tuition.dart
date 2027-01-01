part of 'fee_repository.dart';

extension FeeRecordsSetTuition on FeeRepository {
  /// Changes one record's tuition and logs the old amount, the new amount and
  /// why, in the same write. The same amount again changes nothing.
  Future<void> setTuition(
    String feeId,
    int tuition, {
    String reason = '',
  }) async {
    await ConnectivityGuard.requireOnline();
    final why = FeeRepository._reasonOrDefault(reason, 'Tuition changed');
    await FeeRepository._gate.hold(
      PendingType.feeTuition,
      target: 'student_fees/$feeId',
      summary: 'Change tuition of $feeId',
      payload: () => {'feeId': feeId, 'tuition': tuition, 'reason': why},
    );
    final feeRef = _fees.doc(feeId);
    await _run(() => _firestore.runTransaction((tx) async {
          final snapshot = await tx.get(feeRef);
          if (!snapshot.exists) {
            throw const FeeFailure('This fee record no longer exists.');
          }
          final old = StudentFee.fromFirestore(snapshot).tuition;
          if (old == tuition) return;
          final changeRef = feeRef.collection('tuition_changes').doc();
          tx.set(changeRef, _tuitionChange(old, tuition, why));
          tx.update(feeRef, {
            'tuition': tuition,
            'lastTuitionChangeId': changeRef.id,
            ..._stamp(),
          });
        }));
    await syncStatus(FeeStatusSync.paymentOfFeeId(feeId));
  }
}
