
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import '../models/notice_target.dart';
import '../models/suggestion.dart';

part 'student_account_api_types.dart';
part 'student_account_api_staff.dart';
part 'student_account_api_staff_notice.dart';
part 'student_account_api_classwork.dart';
part 'student_account_api_extra.dart';
part 'student_account_api_suggestions.dart';
part 'student_account_api_activation.dart';

/// Client for the Worker's /student endpoints.
class StudentAccountApi {
  final http.Client _client;
  final Future<String?> Function() _idToken;
  final String _baseUrl;

  StudentAccountApi({
    http.Client? client,
    Future<String?> Function()? idToken,
    String baseUrl = StorageConfig.baseUrl,
  }) : _client = client ?? http.Client(),
       _idToken = idToken ?? _currentIdToken,
       _baseUrl = baseUrl;

  static Future<String?> _currentIdToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  void close() => _client.close();

  Future<StudentAccountStatus> status() async {
    final data = await _send('GET', '/student/status');
    return StudentAccountStatus(linked: data['linked'] == true);
  }

  /// Ends the session on the server. Call as the student signs out.
  Future<void> endSession() async {
    await _send('POST', '/student/signout');
  }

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
