import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import '../models/circular_view.dart';
import '../models/fee_view.dart';
import '../models/student_fee.dart';

part 'circular_lookup_service_answers.dart';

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
}
