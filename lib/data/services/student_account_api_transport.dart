part of 'student_account_api.dart';

extension StudentAccountApiTransport on StudentAccountApi {
  Uri _uri(String path) {
    if (_baseUrl.isEmpty) {
      throw const StudentAccountFailure(
        'Student sign-in is not configured in this build.',
        0,
      );
    }
    final base = Uri.parse(_baseUrl);
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((s) => s.isNotEmpty),
        ...path.split('/').where((s) => s.isNotEmpty),
      ],
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, Object>? body,
    bool signedIn = true,
  }) async {
    final token = signedIn ? await _idToken() : null;
    if (signedIn && token == null) {
      throw const StudentAccountFailure('Please sign in again.', 401);
    }
    final request = http.Request(method, _uri(path))
      ..headers.addAll({
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      })
      ..body = method == 'POST' ? jsonEncode(body ?? <String, Object>{}) : '';
    http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } catch (_) {
      throw const StudentAccountFailure(
        'Could not reach the school server. Check your internet.',
        0,
      );
    }
    Map<String, dynamic> data;
    try {
      data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      data = const {};
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw StudentAccountFailure(
          'The school server returned an invalid response.',
          response.statusCode,
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StudentAccountFailure(
        data['error'] as String? ?? 'Could not complete the request.',
        response.statusCode,
      );
    }
    return data;
  }
}
