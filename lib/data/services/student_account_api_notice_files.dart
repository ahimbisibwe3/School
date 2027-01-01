part of 'student_account_api.dart';

extension StudentAccountNoticeFileCalls on StudentAccountApi {
  /// The bytes of the file on a notice sent to this student.
  Future<Uint8List> noticeFile(String noticeId) async {
    final token = await _idToken();
    if (token == null) {
      throw const StudentAccountFailure('Please sign in again.', 401);
    }
    final request = http.Request('GET', _uri('/student/notices/$noticeId/file'))
      ..headers['Authorization'] = 'Bearer $token';
    http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } catch (_) {
      throw const StudentAccountFailure(
        'Could not reach the school server. Check your internet.',
        0,
      );
    }
    if (response.statusCode != 200) {
      throw StudentAccountFailure(
        'Could not open the file.',
        response.statusCode,
      );
    }
    return response.bodyBytes;
  }

  /// Files sent to this student, their class or their set (senders only).
  Future<List<Map<String, dynamic>>> studentDocuments(String studentId) async {
    final data = await _send('GET', '/student/documents/$studentId');
    return [
      for (final row in (data['documents'] as List? ?? const []))
        if (row is Map<String, dynamic>) row,
    ];
  }

  Future<Uint8List> sentDocumentFile(String noticeId) async {
    final token = await _idToken();
    if (token == null) {
      throw const StudentAccountFailure('Please sign in again.', 401);
    }
    final request =
        http.Request('GET', _uri('/student/documents/file/$noticeId'))
          ..headers['Authorization'] = 'Bearer $token';
    http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } catch (_) {
      throw const StudentAccountFailure(
        'Could not reach the school server. Check your internet.',
        0,
      );
    }
    if (response.statusCode != 200) {
      throw StudentAccountFailure('Could not open the file.', response.statusCode);
    }
    return response.bodyBytes;
  }
}
