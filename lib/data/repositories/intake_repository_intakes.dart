part of 'intake_repository.dart';

extension IntakeRepositoryIntakes on IntakeRepository {
  CollectionReference<Map<String, dynamic>> get _intakes =>
      _firestore.collection('intakes');

  /// Newest first.
  Stream<List<Intake>> watchAll() => _intakes
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => [
            for (final doc in snap.docs) Intake.fromMap(doc.id, doc.data()),
          ]);

  /// One intake by label; null if there is none.
  Future<Intake?> get(String id) async {
    await ConnectivityGuard.requireOnline();
    try {
      final doc = await _intakes.doc(id).get();
      final data = doc.data();
      return data == null ? null : Intake.fromMap(doc.id, data);
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not load the intake. Check your connection and permissions.',
      );
    }
  }

  Future<void> _edit(String id, Map<String, dynamic> fields) {
    final uid = _uid();
    return _write(
      () => _intakes.doc(id).update({
        ...fields,
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  String _uid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Future<void> _write(Future<void> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      await action();
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
