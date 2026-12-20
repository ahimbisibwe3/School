part of 'storage_service.dart';

extension StorageServiceDownloadForOffline on StorageService {
  /// Download. Staff, tutors and students all send their sign-in token; a
  /// student's number comes from the account's link on the Worker.
  Future<File> downloadForOffline({
    required String storagePath,
    required String localPath,
    bool public = false,
  }) async {
    final uri = _uriFor(storagePath);
    // Windows rejects some characters Android allows in a file name.
    final target = safeLocalPath(localPath);
    // Write to a temporary file so a broken download never replaces a good one.
    final partial = File('$target.part');
    try {
      final request = http.Request('GET', uri)
        ..headers.addAll(public
            ? await optionalHeaders()
            : await _headers());
      final streamed = await _client.send(request);
      if (streamed.statusCode != 200) {
        throw DownloadFailedFailure(
          _errorFrom(await http.Response.fromStream(streamed)),
        );
      }
      await streamed.stream.pipe(partial.openWrite());
      return await partial.rename(target);
    } on AppFailure {
      rethrow;
    } catch (e) {
      if (await partial.exists()) await partial.delete();
      throw const DownloadFailedFailure(
        'Download failed. Check your connection and try again.',
      );
    }
  }

  Uri _uriFor(String storagePath) {
    if (_baseUrl.isEmpty) {
      throw const UploadFailedFailure(
        'File storage is not set up in this build.',
      );
    }
    final base = Uri.parse(_baseUrl);
    return base.replace(pathSegments: [
      ...base.pathSegments.where((s) => s.isNotEmpty),
      'files',
      ...storagePath.split('/'),
    ]);
  }

  Future<Map<String, String>> _headers() async {
    final token =
        await (_auth ?? FirebaseAuth.instance).currentUser?.getIdToken();
    if (token == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return {'Authorization': 'Bearer $token'};
  }

  String? _errorFrom(http.Response response) {
    try {
      return (jsonDecode(response.body) as Map<String, dynamic>)['error']
          as String?;
    } catch (_) {
      return null;
    }
  }
}
