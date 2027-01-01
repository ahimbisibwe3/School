import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import '../models/admission.dart';
import '../models/letter_to_confirm.dart';

part 'admission_api_close.dart';
part 'admission_api_applications.dart';
part 'admission_api_letter.dart';
part 'admission_api_record_interview.dart';
part 'admission_api_respond.dart';

/// The Worker refused or could not do an admission request. [status] is the
/// HTTP status, or 0 when the server could not be reached.
class AdmissionFailure extends AppFailure {
  final int status;
  const AdmissionFailure(super.message, this.status);
}

/// An application started but not yet submitted; only [token] can change it.
typedef AdmissionDraft = ({String id, String token});

/// The admission endpoints. Applicants need no sign-in; the staff calls send
/// the signed-in account's token.
class AdmissionApi {
  final http.Client _client;
  final String _baseUrl;

  final Future<String?> Function() _idToken;

  AdmissionApi({
    http.Client? client,
    Future<String?> Function()? idToken,
    String baseUrl = StorageConfig.baseUrl,
  })  : _client = client ?? http.Client(),
        _idToken = idToken ?? _currentIdToken,
        _baseUrl = baseUrl;

  static Future<String?> _currentIdToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  /// The wording new admission letters start from.
  Future<({String requirements, String schoolInfo})> offerTemplate() async {
    final data = await _send('GET', '/admissions/offer-template', staff: true);
    return (
      requirements: data['requirements'] as String? ?? '',
      schoolInfo: data['schoolInfo'] as String? ?? '',
    );
  }
}
