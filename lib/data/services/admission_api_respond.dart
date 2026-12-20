part of 'admission_api.dart';

extension AdmissionApiRespond on AdmissionApi {
  Future<http.Response> _respond(
    http.Request request, {
    bool staff = false,
  }) async {
    if (staff) {
      final idToken = await _idToken();
      if (idToken == null) {
        throw const AdmissionFailure('Please sign in again.', 401);
      }
      request.headers['Authorization'] = 'Bearer $idToken';
    }
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 90)),
      );
    } on TimeoutException {
      throw const AdmissionFailure(
          'The connection is too slow. Try again.', 0);
    } on Exception {
      throw const AdmissionFailure(
          'Could not reach the school. Check your connection and try again.', 0);
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? json,
    Uint8List? bytes,
    String? token,
    Map<String, String>? headers,
    bool staff = false,
  }) async {
    final request = http.Request(
      method,
      Uri.parse('$_baseUrl$path').replace(queryParameters: query),
    );
    if (token != null) request.headers['X-Application-Token'] = token;
    if (headers != null) request.headers.addAll(headers);
    if (json != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(json);
    }
    if (bytes != null) request.bodyBytes = bytes;

    final response = await _respond(request, staff: staff);
    if (response.statusCode == 204) return const {};
    Object? data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      data = null;
    }
    if (response.statusCode >= 300 || data is! Map<String, dynamic>) {
      final message = data is Map ? data['error'] : null;
      throw AdmissionFailure(
        message is String ? message : 'Something went wrong. Please try again.',
        response.statusCode,
      );
    }
    return data;
  }
}
