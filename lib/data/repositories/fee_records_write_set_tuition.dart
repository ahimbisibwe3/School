part of 'fee_repository.dart';

extension FeeRecordsWriteSetTuition on FeeRepository {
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

  /// Adds payment and total atomically; a [paymentId] records only once.
  Future<void> recordPayment(
    String feeId,
    FeePayment payment, {
    String? paymentId,
    String? preparedBy,
  }) async {
    await ConnectivityGuard.requireOnline();
    await FeeRepository._gate.hold(
      PendingType.feePayment,
      target: 'student_fees/$feeId',
      summary: 'Payment of ${payment.amount} on $feeId',
      payload: () => {
        'feeId': feeId,
        'amount': payment.amount,
        'method': payment.method.name,
        'reference': payment.reference.trim(),
        'paidAt': (payment.paidAt ?? DateTime.now()).millisecondsSinceEpoch,
        // Who entered it, kept if a senior approves it.
        'preparedBy': _uid,
      },
    );
    final feeRef = _fees.doc(feeId);
    final paymentRef = feeRef.collection('payments').doc(paymentId);
    final paidAt = payment.paidAt ?? DateTime.now();
    final isReceipt = payment.method != PaymentMethod.correction;
    final receiptRef = _firestore
        .collection('fee_receipt_refs')
        .doc(_receiptKey(payment.reference));
    await _run(() => _firestore.runTransaction((tx) async {
          final snapshot = await tx.get(feeRef);
          if (!snapshot.exists) {
            throw const FeeFailure('This fee record no longer exists.');
          }
          if (paymentId != null && (await tx.get(paymentRef)).exists) return;
          // One receipt or slip number is used once, across all students.
          if (isReceipt && (await tx.get(receiptRef)).exists) {
            throw const FeeFailure(
              'This receipt or slip number was already recorded.',
            );
          }
          final paid = StudentFee.fromFirestore(snapshot).paid + payment.amount;
          if (paid < 0) {
            throw const FeeFailure(
              'A correction cannot take the amount paid below zero.',
            );
          }
          tx.set(paymentRef, {
            'amount': payment.amount,
            'method': payment.method.name,
            'reference': payment.reference.trim(),
            'paidAt': Timestamp.fromDate(paidAt),
            if (preparedBy != null && preparedBy != _uid)
              'preparedBy': preparedBy,
            'recordedBy': _uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          if (isReceipt) {
            tx.set(receiptRef, {
              'feeId': feeId,
              'paymentId': paymentRef.id,
              'recordedBy': _uid,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          tx.update(feeRef, {
            'paid': paid,
            'lastPaymentId': paymentRef.id,
            ..._stamp(),
          });
        }));
    await syncStatus(FeeStatusSync.paymentOfFeeId(feeId));
  }

  /// Upper case; anything but letters and digits becomes a dash, so it is a
  /// valid document id.
  static String _receiptKey(String reference) => reference
      .trim()
      .toUpperCase()
      .replaceAll(RegExp(r'[^A-Z0-9]+'), '-');
}
