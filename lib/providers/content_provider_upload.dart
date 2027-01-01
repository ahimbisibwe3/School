// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'content_provider.dart';

extension ContentProviderUpload on ContentProvider {
  /// Upload, updating [uploadProgress] from 0 to 1.
  Future<void> uploadContent({
    required String subjectId,
    required String tutorId,
    required String category,
    required File file,
    required String fileName,
    required String fileExtension,
    required int fileSizeBytes,
    String? description,
    String? topic,
  }) async {
    _isUploading = true;
    _uploadProgress = 0.0;
    _lastError = null;
    notifyListeners();

    try {
      await _repository.uploadContent(
        subjectId: subjectId,
        tutorId: tutorId,
        category: category,
        file: file,
        fileName: fileName,
        fileExtension: fileExtension,
        fileSizeBytes: fileSizeBytes,
        description: description,
        topic: topic,
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners();
        },
      );
    } on AppFailure catch (e) {
      _lastError = e;
      rethrow;
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }
}
