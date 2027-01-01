part of 'circular_repository.dart';

extension CircularReceipts on CircularRepository {
  /// By payment number. The document id starts with the semester.
  Stream<Map<String, CircularReceipt>> _watchReceipts(String semester) =>
      _firestore
          .collection('circular_receipts')
          .where(FieldPath.documentId,
              isGreaterThanOrEqualTo: '${semester}_')
          .where(FieldPath.documentId, isLessThan: '${semester}_\uf8ff')
          .snapshots()
          .map(
            (snap) => {
              for (final d in snap.docs)
                CircularReceipt.fromMap(d.id, d.data()).paymentNumber:
                    CircularReceipt.fromMap(d.id, d.data()),
            },
          );

  Future<void> _saveReceiptGated(CircularReceipt receipt) async {
    await CircularRepository._gate.hold(
      PendingType.circularReceipts,
      target: receipt.semester,
      summary: 'Requirements received, ${receipt.paymentNumber}, '
          'circular ${receipt.semester}',
      payload: () => {
        'semester': receipt.semester,
        'paymentNumber': receipt.paymentNumber,
        'items': receipt.storedItems,
      },
    );
    await _saveReceipt(receipt);
  }

  Future<void> _saveReceipt(CircularReceipt receipt) => _run(() async {
        final parent = await _circular(receipt.semester).get();
        if (!parent.exists || parent.data()!['status'] != 'published') {
          throw const CircularFailure(
            'Requirements are recorded after the circular is published.',
          );
        }
        await _firestore
            .collection('circular_receipts')
            .doc(receipt.id)
            .set({...receipt.toMap(), ..._stamp()});
      });
}
