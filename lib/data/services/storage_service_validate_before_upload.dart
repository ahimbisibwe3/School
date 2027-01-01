part of 'storage_service.dart';

extension StorageServiceValidateBeforeUpload on StorageService {
  /// Check type and size before any network call; throws a typed failure.
  void validateBeforeUpload({
    required int fileSizeBytes,
    required String fileExtension,
  }) {
    if (!UploadRules.isExtensionAllowed(fileExtension)) {
      throw const UnsupportedFileTypeFailure();
    }
    if (!UploadRules.isWithinSizeLimit(fileSizeBytes)) {
      throw const FileTooLargeFailure();
    }
  }

  /// Upload with progress; returns the file URL.
  Future<String> uploadFile({
    required File file,
    required String storagePath,
    void Function(double progress)? onProgress,
  }) async {
    final uri = _uriFor(storagePath);
    try {
      final total = await file.length();
      final headers = await _headers();

      var sent = 0;
      final body = file.openRead().map((chunk) {
        sent += chunk.length;
        if (total > 0) onProgress?.call(sent / total);
        return chunk;
      });
      final request = _FileUpload(uri, body)
        ..contentLength = total
        ..headers.addAll(headers);

      final response = await http.Response.fromStream(
        await _client.send(request),
      );
      if (response.statusCode != 201) {
        throw UploadFailedFailure(_errorFrom(response));
      }
      return uri.toString();
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw const UploadFailedFailure(
        'Upload failed. Check your connection and try again.',
      );
    }
  }

  /// Permanent delete; already gone counts as success.
  Future<void> deleteFile(String storagePath) async {
    final uri = _uriFor(storagePath);
    try {
      final response = await _client.delete(uri, headers: await _headers());
      if (response.statusCode != 204) {
        throw UploadFailedFailure(_errorFrom(response));
      }
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw const UploadFailedFailure(
        'Could not delete the file. Check your connection and try again.',
      );
    }
  }

  /// Where [storagePath] is served. Throws if storage is not set up.
  Uri urlFor(String storagePath) => _uriFor(storagePath);

  /// The sign-in header, or nothing for the public.
  Future<Map<String, String>> optionalHeaders() async {
    final token =
        await (_auth ?? FirebaseAuth.instance).currentUser?.getIdToken();
    return token == null ? {} : {'Authorization': 'Bearer $token'};
  }
}
