part of 'uhpab_repository.dart';

extension UhpabRepositorySet on UhpabRepository {
  /// Writes one course unit or document and leaves the others alone. With
  /// [unpublish], that subject also comes off `publishedUnits`.
  Future<void> _set(
    String studentNumber,
    String map,
    String id,
    Object value, {
    String? unpublish,
  }) =>
      _write((uid) {
        return _doc(studentNumber).set(
          {
            'studentNumber': studentNumber,
            map: {id: value},
            if (unpublish != null)
              'publishedUnits': FieldValue.arrayRemove([unpublish]),
            'updatedBy': uid,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(
            mergeFields: [
              'studentNumber',
              FieldPath([map, id]),
              if (unpublish != null) 'publishedUnits',
              'updatedBy',
              'updatedAt',
            ],
          ),
        );
      });

  Future<void> _write(Future<void> Function(String uid) write) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await write(uid);
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
