part of 'fee_repository.dart';

extension FeeClassTuitionCommitTuition on FeeRepository {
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
