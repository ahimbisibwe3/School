part of 'content_repository.dart';

extension ContentRepositoryWatchMainList on ContentRepository {
  /// Non-archived files, newest first.
  Stream<List<ContentItem>> watchMainList(String subjectId) {
    return _content
        .where('subjectId', isEqualTo: subjectId)
        .where('isArchived', isEqualTo: false)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ContentItem.fromFirestore).toList());
  }

  /// Archived files.
  Stream<List<ContentItem>> watchArchive(String subjectId) {
    return _content
        .where('subjectId', isEqualTo: subjectId)
        .where('isArchived', isEqualTo: true)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ContentItem.fromFirestore).toList());
  }

  /// A refused or failed write becomes a message the person can read, not a
  /// silent failure. The Firebase code is kept so the cause can be told.
  Future<void> _change(
    String contentItemId,
    Map<Object, Object?> fields,
  ) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _content
          .doc(contentItemId)
          .update(fields)
          .timeout(const Duration(seconds: 20));
    } on FirebaseException catch (e) {
      throw UnknownFailure(
        e.code == 'permission-denied'
            ? 'Not allowed: only the tutor who uploaded this file, while '
                'assigned to the subject, can change it. (permission-denied)'
            : 'Could not save the change (${e.code}). Check your connection '
                'and try again.',
      );
    } on TimeoutException {
      throw const UnknownFailure(
        'The change did not reach the server. Check your connection and try '
        'again.',
      );
    }
  }

  /// Manual archive, the only way isArchived becomes true.
  Future<void> archiveItem(String contentItemId) =>
      _change(contentItemId, {'isArchived': true});

  /// Return to the main list.
  Future<void> unarchiveItem(String contentItemId) =>
      _change(contentItemId, {'isArchived': false});

  Future<void> updateDescription({
    required String contentItemId,
    required String description,
  }) =>
      _change(contentItemId, {'description': description});

  /// A tutor relabels their own file. Same 2 to 60 character rule as upload.
  Future<void> updateCategory({
    required String contentItemId,
    required String category,
  }) async {
    final clean = cleanCategory(category);
    if (clean == null) {
      throw const UnknownFailure(
        'The category must be $kCategoryMinLength to $kCategoryMaxLength '
        'characters.',
      );
    }
    await _change(contentItemId, {'category': clean});
  }

  /// Permanently removes record and stored file.
  Future<void> deleteItem({
    required String contentItemId,
    required String storagePath,
  }) async {
    await ConnectivityGuard.requireOnline();
    // The Worker checks ownership against the record, so the file goes first.
    // Removing a missing file counts as done, so a repeat finishes the job.
    await _storageService.deleteFile(storagePath);
    try {
      await _content.doc(contentItemId).delete();
    } on FirebaseException {
      throw const UnknownFailure(
        'The file was removed but its entry is still listed. Tap Delete '
        'again to finish.',
      );
    }
  }
}
