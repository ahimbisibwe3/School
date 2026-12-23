part of 'student_account_api.dart';

/// Notices from custom-position staff to students, and a student opening
/// the file of one.
extension StudentAccountStaffNoticeCalls on StudentAccountApi {
  /// Active students, with name and class/set only.
  Future<List<NoticeTarget>> noticeTargets() async {
    final data = await _send('GET', '/student/notices/targets');
    return [
      for (final row in (data['students'] as List? ?? const []))
        if (row is Map<String, dynamic>) ?NoticeTarget.fromJson(row),
    ];
  }

  /// Upload first, then send with [fileName]; [requestId] ties them together.
  Future<void> uploadNoticeFile({
    required String requestId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final token = await _idToken();
    if (token == null) {
      throw const StudentAccountFailure('Please sign in again.', 401);
    }
    final request = http.Request(
      'PUT',
      _uri('/student/notices/file/$requestId/$fileName'),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..bodyBytes = bytes;
    http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } catch (_) {
      throw const StudentAccountFailure(
        'Could not reach the school server. Check your internet.',
        0,
      );
    }
    if (response.statusCode == 409) return; // already uploaded: a retry
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String? message;
      try {
        message = (jsonDecode(utf8.decode(response.bodyBytes))
            as Map<String, dynamic>)['error'] as String?;
      } catch (_) {}
      throw StudentAccountFailure(
        message ?? 'Could not upload the file.',
        response.statusCode,
      );
    }
  }

  Future<void> sendStaffNotice({
    required String requestId,
    required String title,
    required String body,
    required NoticeScope scope,
    String? fileName,
    String? eventDate,
  }) async {
    await _send('POST', '/student/notices', body: {
      'requestId': requestId,
      'title': title,
      'body': body,
      'scope': scope.toJson(),
      if (fileName != null) 'fileName': fileName,
      if (eventDate != null) 'eventDate': eventDate,
    });
  }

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
