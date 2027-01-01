part of 'device_access_api.dart';

extension DeviceAccessApiSend on DeviceAccessApi {
  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, Object>? body,
    bool signedIn = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (signedIn) {
      final user = _auth.currentUser;
      final token = user == null ? null : await user.getIdToken();
      if (token == null) {
        throw const UnauthorizedActionFailure('Please sign in again.');
      }
      headers['Authorization'] = 'Bearer $token';
      if (path == '/devices') headers['X-Device-Id'] = await DeviceIdentity.id();
    }
    final request = http.Request(method, _uri(path))
      ..headers.addAll(headers)
      ..body = method == 'POST' ? jsonEncode(body ?? <String, Object>{}) : '';
    http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } catch (_) {
      throw const UnknownFailure('Could not reach the school server. Check your internet.');
    }
    if (response.statusCode == 204) return {};
    Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw DeviceAccessFailure(
          'The school server returned an invalid response.', response.statusCode);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DeviceAccessFailure(
        data['error'] as String? ?? 'Could not complete the request.',
        response.statusCode,
      );
    }
    return data;
  }
}
