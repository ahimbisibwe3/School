part of 'trash_repository.dart';

extension TrashRepositoryTrash on TrashRepository {
  CollectionReference<Map<String, dynamic>> get _trash =>
      _firestore.collection('trash');

  DocumentReference<Map<String, dynamic>> get _semester =>
      _firestore.collection('settings').doc('semester');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  /// Newest first. Items of a kind this app does not know are left out.
  Stream<List<TrashItem>> watchAll() => _trash.snapshots().map(
        (snap) => TrashItem.sorted([
          for (final d in snap.docs)
            if (TrashItem.fromMap(d.id, d.data()) case final item?) item,
        ]),
      );

  /// Adds the move to Trash to [batch]: the item is written and [original] is
  /// deleted together, so a failed delete never loses the data. [data] is what
  /// the original held (or should read as when restored).
  void stage(
    WriteBatch batch, {
    required TrashKind kind,
    required DocumentReference<Map<String, dynamic>> original,
    required Map<String, dynamic> data,
    required String label,
  }) {
    // A report's item has a fixed id, which the report's delete rule checks.
    final ref = kind == TrashKind.disciplineReport
        ? _trash.doc('discipline_report_${original.id}')
        : _trash.doc();
    batch
      ..set(ref, {
        'kind': kind.wire,
        'label': label.trim().isEmpty ? original.id : label.trim(),
        'originalPath': original.path,
        'snapshot': data,
        'deletedBy': _uid,
        'deletedAt': FieldValue.serverTimestamp(),
      })
      ..delete(original);
  }

  /// Recreates the original and removes the item, in one batch. Refuses when
  /// something now sits at the original's path.
  Future<void> restore(TrashItem item) async {
    final uid = _uid;
    final original = _firestore.doc(item.originalPath);
    await _run(() async {
      if ((await original.get()).exists) {
        throw UnknownFailure(
          '"${item.label}" cannot be restored because a ${item.kind.label.toLowerCase()} '
          'with the same ID exists again. Delete or rename that one first.',
        );
      }
      final batch = _firestore.batch()
        ..set(
          original,
          TrashRestore.prepare(
            item,
            uid: uid,
            serverTime: FieldValue.serverTimestamp(),
          ),
        )
        ..delete(_trash.doc(item.id));
      await batch.commit();
    }, _restoreFailure(item));
  }

  /// The semester end date, live; null date while none is set.
  Stream<SemesterEnd> watchSemester() => _semester
      .snapshots()
      .map((snap) => SemesterEnd.fromMap(snap.data()));

  /// Sets the date. The Worker's own markers on the document are not touched.
  Future<void> setSemesterEnd(DateTime date) => _run(
        () => _semester.set({
          'endsOn': SemesterEnd.format(date),
          'updatedBy': _uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
        'Could not save the date. Check your connection and permissions.',
      );
}
