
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
part 'student_account_api_activation_issue_activation_code.dart';
part 'student_account_api_notice_files.dart';
part 'student_account_api_transport.dart';
part 'student_account_api_account.dart';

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
    final due = data['deletionDueAt'];
    return StudentAccountStatus(
      linked: data['linked'] == true,
      deletionDueAt: due is String ? DateTime.tryParse(due)?.toLocal() : null,
    );
  }

  /// Ends the session on the server. Call as the student signs out.
  Future<void> endSession() async {
    await _send('POST', '/student/signout');
  }
}
