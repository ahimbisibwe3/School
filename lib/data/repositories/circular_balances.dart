part of 'circular_repository.dart';

extension CircularBalances on CircularRepository {
  Stream<Map<String, CarriedBalance>> _watchBalances(String semester) =>
      _firestore
          .collection('circular_balances')
          .where('semester', isEqualTo: semester)
          .snapshots()
          .map(
            (snap) => {
              for (final d in snap.docs)
                d.data()['paymentNumber'] as String:
                    CarriedBalance.fromMap(d.data()),
            },
          );

  Future<void> _saveBalances(List<CarriedBalance> balances) => _run(() async {
        final semester = balances.first.semester;
        if (balances.any((b) => b.semester != semester)) {
          throw const CircularFailure('Save one circular at a time.');
        }
        final parent = await _circular(semester).get();
        if (!parent.exists || parent.data()!['status'] != 'draft') {
          throw const CircularFailure(
            'Balances can be set only while the circular is a draft.',
          );
        }
        // A batch holds 500 writes; stay under it.
        for (var i = 0; i < balances.length; i += 400) {
          final batch = _firestore.batch();
          for (final b in balances.skip(i).take(400)) {
            batch.set(
              _firestore.collection('circular_balances').doc(b.id),
              {...b.toMap(), ..._stamp()},
            );
          }
          await batch.commit();
        }
      });
}
