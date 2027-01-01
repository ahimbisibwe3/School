part of 'circular_repository.dart';

/// Private helpers: reading, the stamp and the online check.
extension CircularSupport on CircularRepository {
  Circular _parse(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Circular.fromMap(
        doc.id,
        doc.data()!,
        publishedAt: (doc.data()!['publishedAt'] as Timestamp?)?.toDate(),
      );

  List<CircularClass> _classes(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map((d) => CircularClass.fromMap(d.data())).toList()
        ..sort((a, b) => a.classKey.compareTo(b.classKey));

  Future<List<CircularClass>> _loadClasses(String semester) async =>
      _classes(await _circular(semester).collection('classes').get());

  void _check(List<String> problems) {
    if (problems.isNotEmpty) throw CircularFailure(problems.join(' '));
  }

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Map<String, dynamic> _stamp() => {
        'updatedBy': _uid,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Future<void> _run(Future<void> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      await action();
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw CircularFailure(
        e.code == 'permission-denied'
            ? 'You cannot change this circular. Only the senior Bursar edits '
                'it, and not after it is published.'
            : 'Could not save. Check your connection and try again.',
      );
    }
  }
}
