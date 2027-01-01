import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import 'device_identity.dart';

part 'device_access_api_remembered_device.dart';
part 'device_access_api_close.dart';
part 'device_access_api_send.dart';
part 'device_access_api_delete.dart';

/// The Worker refused or could not do a device or access-code request.
/// [status] is the HTTP status: 403 means a wrong or missing code, 429 a lockout.
class DeviceAccessFailure extends AppFailure {
  final int status;
  const DeviceAccessFailure(super.message, this.status);
}

class RegisterResult {
  /// Set when a code was used up: the replacement, to be shown and saved.
  final String? newCode;
  const RegisterResult({this.newCode});
}

class AccessCodeStatus {
  final bool exists;
  final bool confirmed;
  const AccessCodeStatus({required this.exists, required this.confirmed});
}

/// Client for the Worker's staff device and access-code endpoints.
class DeviceAccessApi {
  final http.Client _client;
  final FirebaseAuth _auth;
  final String _baseUrl;

  DeviceAccessApi({
    http.Client? client,
    FirebaseAuth? auth,
    String baseUrl = StorageConfig.baseUrl,
  })  : _client = client ?? http.Client(),
        _auth = auth ?? FirebaseAuth.instance,
        _baseUrl = baseUrl;
}
