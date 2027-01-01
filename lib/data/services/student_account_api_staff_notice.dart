part of 'student_account_api.dart';

/// Notices from custom-position staff to students, and a student opening
/// the file of one.
extension StudentAccountStaffNoticeCalls on StudentAccountApi {
  /// Classes and sets with students studying now (programme, year, set). The
  /// Registrar and the Bursar also get the students, with name and class/set;
  /// custom staff never get a name.
  Future<NoticeTargets> noticeTargets() async {
    final data = await _send('GET', '/student/notices/targets');
    return NoticeTargets.fromJson(data);
  }

  /// The names of students found in [text], for a public post. Only names that
  /// are in the text come back; the list of students never leaves the Worker.
  Future<List<String>> namedStudents(String text) async {
    final data = await _send('POST', '/student/notices/names', body: {'text': text});
    return [
      for (final name in (data['named'] as List? ?? const []))
        if (name is String) name,
    ];
  }

  /// The number and name of the student studying now with [admissionNumber],
  /// for a discipline report. Any verified staff may ask; nothing else about
  /// the student comes back. Throws when no student has that number.
  Future<({String admissionNumber, String name})> disciplineStudent(
      String admissionNumber) async {
    final data = await _send('POST', '/discipline/student',
        body: {'admissionNumber': admissionNumber});
    return (
      admissionNumber: data['admissionNumber'] as String? ?? admissionNumber,
      name: data['name'] as String? ?? '',
    );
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
    bool studentOnly = false,
  }) async {
    // The student page uses its own endpoint, which can reach one student and
    // nobody else; the server enforces that, not the app.
    await _send('POST', studentOnly ? '/student/notices/one-student' : '/student/notices', body: {
      'requestId': requestId,
      'title': title,
      'body': body,
      'scope': scope.toJson(),
      if (fileName != null) 'fileName': fileName,
      if (eventDate != null) 'eventDate': eventDate,
    });
  }
}
