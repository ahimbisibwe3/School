part of 'circular_repository.dart';

extension CircularWriteDates on CircularRepository {
  Future<void> _saveDates(
    String semester,
    String classKey,
    CircularDates dates,
  ) async {
    _check(dates.problems);
    await CircularRepository._gate.hold(
      PendingType.circularDates,
      target: '$semester/$classKey',
      summary: 'Circular $semester: dates for $classKey',
      payload: () => {
        'semester': semester,
        'classKey': classKey,
        ...dates.toMap(),
      },
    );
    // The Registrar's own name and position are kept with the dates, since
    // the Bursar and students cannot read the Registrar's staff record. An
    // assistant's save keeps the signature already on [dates].
    final signer = await _registrarSignature();
    final signed =
        signer == null ? dates : dates.signedBy(signer.name, signer.position);
    await _run(
      () => _circular(semester)
          .collection('dates')
          .doc(classKey)
          .set({...signed.toMap(), ..._stamp()}),
    );
  }

  /// The signed-in person's name and position if they are the Registrar.
  Future<({String name, String position})?> _registrarSignature() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    try {
      final data = (await _firestore.collection('staff').doc(uid).get()).data();
      if (data == null || data['role'] != 'registrar') return null;
      String clip(Object? v) =>
          v is String && v.trim().length > 100 ? v.trim().substring(0, 100) : (v is String ? v.trim() : '');
      final name = clip(data['name']);
      if (name.isEmpty) return null;
      final position = clip(data['position']);
      return (name: name, position: position.isEmpty ? 'Registrar' : position);
    } on FirebaseException {
      return null;
    }
  }

  Future<void> _saveBalancesGated(List<CarriedBalance> balances) async {
    for (final b in balances) {
      _check(b.problems);
    }
    if (balances.isEmpty) return;
    final semester = balances.first.semester;
    await CircularRepository._gate.hold(
      PendingType.circularBalances,
      target: semester,
      summary: '${balances.length} balance(s) from before, circular $semester',
      payload: () => {'balances': [for (final b in balances) b.toMap()]},
    );
    await _saveBalances(balances);
  }
}
