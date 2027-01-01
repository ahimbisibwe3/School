part of 'content_repository.dart';

extension ContentRepositoryContent on ContentRepository {
  CollectionReference<Map<String, dynamic>> get _content =>
      _firestore.collection('content_items');

  /// Checks assignment before uploading anything. Always creates a new item.
  Future<ContentItem> uploadContent({
    required String subjectId,
    required String tutorId,
    required String category,
    required File file,
    required String fileName,
    required String fileExtension,
    required int fileSizeBytes,
    String? description,

    /// Topic; topic-limited tutors must give one.
    String? topic,
    void Function(double progress)? onProgress,
  }) async {
    await ConnectivityGuard.requireOnline();
    final cleanName = cleanCategory(category);
    if (cleanName == null) {
      throw const UnknownFailure(
        'The category must be $kCategoryMinLength to $kCategoryMaxLength '
        'characters.',
      );
    }
    final isAssigned = await _authChecker.isTutorAssignedToSubject(
      tutorId: tutorId,
      subjectId: subjectId,
    );
    if (!isAssigned) {
      throw const NotAssignedFailure();
    }

    _storageService.validateBeforeUpload(
      fileSizeBytes: fileSizeBytes,
      fileExtension: fileExtension,
    );

    // No slashes; Worker caps names at 200 (keeps the extension).
    var objectName =
        '${DateTime.now().millisecondsSinceEpoch}_${fileName.replaceAll(RegExp(r'[/\\\x00-\x1f]'), '_')}';
    if (objectName.length > 180) {
      objectName = objectName.substring(objectName.length - 180);
    }
    final storagePath = 'subjects/$subjectId/content/$objectName';

    final downloadUrl = await _storageService.uploadFile(
      file: file,
      storagePath: storagePath,
      onProgress: onProgress,
    );

    final actualSize = await file.length();

    final draft = ContentItem(
      id: '',
      subjectId: subjectId,
      category: cleanName,
      uploadedByTutorId: tutorId,
      fileName: fileName,
      fileUrl: downloadUrl,
      storagePath: storagePath,
      fileExtension: fileExtension,
      fileSizeBytes: actualSize,
      isArchived: false, // every new upload starts unarchived — no exceptions
      description: description,
      uploadedAt: DateTime.now(),
      topic: topic,
    );

    final DocumentReference<Map<String, dynamic>> docRef;
    try {
      docRef = await _content.add(draft.toFirestore());
    } catch (_) {
      // No record will ever point at the stored file: remove it, best effort.
      try {
        await _storageService.deleteFile(storagePath);
      } catch (_) {}
      rethrow;
    }
    final snapshot = await docRef.get();
    return ContentItem.fromFirestore(snapshot);
  }
}
