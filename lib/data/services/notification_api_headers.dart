part of 'notification_api.dart';

extension NotificationApiHeaders on NotificationApi {
  Future<Map<String, String>> _headers() async {
    final user = _auth.currentUser;
    if (user == null) throw const UnauthorizedActionFailure('Please sign in again.');
    final token = await user.getIdToken();
    if (token == null) throw const UnauthorizedActionFailure('Please sign in again.');
    return {'Authorization': 'Bearer $token'};
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, Object> body) async {
    final response = await _client.post(
      _uri(path),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const UnknownFailure('The notification service returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw UnknownFailure(data['error'] as String? ?? 'Could not complete the notification request.');
    }
    return data;
  }
}
