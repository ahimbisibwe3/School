import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import '../models/circular_view.dart';
import '../models/fee_view.dart';
import '../models/student_fee.dart';

/// A student's circular via the Worker; nothing is stored. The same check as
/// the fee lookup: a signed-in student sends the token and the payment code,
/// a parent sends the code, a guardian name and two answers.
class CircularLookupService {
  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function() _idToken;

  CircularLookupService({
    http.Client? client,
    String baseUrl = StorageConfig.baseUrl,
    Future<String?> Function()? idToken,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl,
       _idToken = idToken ?? _currentIdToken;

  static Future<String?> _currentIdToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  /// Signed in, no payment code needed (the Worker ignores a typed one).
  Future<CircularView> forStudent([String code = '']) async {
    final token = await _idToken();
    if (token == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return _ask({
      if (code.isNotEmpty) 'code': StudentFee.normalizeNumber(code),
    }, token: token);
  }

  /// Fetches the uploaded file of this student's circular, asking the same
  /// way the circular itself was asked for.
  Future<Uint8List> Function() fileForStudent([String code = '']) => () async {
    final token = await _idToken();
    if (token == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return _file({
      if (code.isNotEmpty) 'code': StudentFee.normalizeNumber(code),
    }, token: token);
  };

  Future<Uint8List> Function() fileWithAnswers(
    String code,
    String guardian,
    Map<FeeQuestion, String> answers,
  ) =>
      () => _file(_answersBody(code, guardian, answers));

  Future<CircularView> withAnswers(
    String code,
    String guardian,
    Map<FeeQuestion, String> answers,
  ) => _ask(_answersBody(code, guardian, answers));

  Map<String, Object> _answersBody(
    String code,
    String guardian,
    Map<FeeQuestion, String> answers,
  ) => {
    'code': StudentFee.normalizeNumber(code),
    'guardian': guardian.trim(),
    'answers': {
      for (final entry in answers.entries) entry.key.name: entry.value.trim(),
    },
  };

  Future<Uint8List> _file(Map<String, Object> body, {String? token}) async {
    try {
      final response = await _client
          .post(
            Uri.parse(
              '${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/circular/file',
            ),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(minutes: 2));
      if (response.statusCode != 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
        throw CircularFailure(
          data['error'] as String? ?? 'Could not get the file. Try again.',
        );
      }
      return response.bodyBytes;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const CircularFailure(
        'Could not get the file. Check your connection and try again.',
      );
    }
  }

  Future<CircularView> _ask(Map<String, Object> body, {String? token}) async {
    if (_baseUrl.isEmpty) {
      throw const CircularFailure('The circular is not set up in this build.');
    }
    try {
      final response = await _client
          .post(
            Uri.parse('${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/circular'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw CircularFailure(
          data['error'] as String? ?? 'Could not load the circular. Try again.',
        );
      }
      return CircularView.fromJson(data);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const CircularFailure(
        'Could not load the circular. Check your connection and try again.',
      );
    }
  }
}
