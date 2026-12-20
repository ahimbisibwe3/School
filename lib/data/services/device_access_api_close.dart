part of 'device_access_api.dart';

extension DeviceAccessApiClose on DeviceAccessApi {
  void close() => _client.close();

  /// Is this device remembered for anyone? Needs no sign-in.
  Future<bool> isRecognised() async {
    final data = await _send('POST', '/device/status',
        body: {'deviceId': await DeviceIdentity.id()}, signedIn: false);
    return data['recognised'] == true;
  }

  /// Remembers this device. When registration is closed [code] is needed;
  /// a wrong or missing one fails with status 403, a lockout with 429.
  Future<RegisterResult> registerDevice({String? code}) async {
    final data = await _send('POST', '/device/register', body: {
      'deviceId': await DeviceIdentity.id(),
      'platform': DeviceIdentity.platform(),
      'name': DeviceIdentity.label(),
      if (code != null) 'code': code,
    });
    return RegisterResult(newCode: data['newCode'] as String?);
  }

  Future<AccessCodeStatus> codeStatus() async {
    final data = await _send('GET', '/access-code');
    return AccessCodeStatus(
      exists: data['exists'] == true,
      confirmed: data['confirmed'] == true,
    );
  }

  /// The first code, or a replacement. Changing a confirmed code needs the
  /// password or Google to have been entered a moment ago (see
  /// [refreshSignIn]). The code is shown once; the server keeps only a hash.
  Future<String> createCode() async {
    final data = await _send('POST', '/access-code');
    return data['code'] as String;
  }

  Future<void> confirmCode() async {
    await _send('POST', '/access-code/confirm');
  }

  /// Principal, Deputy or Leading Director: a new code for [uid], to hand over.
  /// The person's old code stops working at once. Who may do this for whom is
  /// decided by the Worker (403 if not allowed).
  Future<String> issueCodeFor(String uid) async {
    final data = await _send('POST', '/access-code/issue', body: {'uid': uid});
    return data['code'] as String;
  }

  /// Removes the code and devices of a suspended or terminated account.
  /// The Worker refuses an active one (409).
  Future<void> cancelAccessFor(String uid) async {
    await _send('POST', '/access-code/cancel', body: {'uid': uid});
  }

  Future<List<RememberedDevice>> devices() async {
    final data = await _send('GET', '/devices');
    return [
      for (final d in data['devices'] as List)
        RememberedDevice.fromJson(d as Map<String, dynamic>),
    ];
  }

  Future<void> removeDevice(String id) async {
    await _send('DELETE', '/device/${Uri.encodeComponent(id)}');
  }

  /// Forces a fresh sign-in token, so the server sees the password or Google
  /// check that was just made.
  Future<void> refreshSignIn() async {
    await _auth.currentUser?.getIdToken(true);
  }

  Uri _uri(String path) {
    if (_baseUrl.isEmpty) {
      throw const UnknownFailure('Device access is not configured in this build.');
    }
    final base = Uri.parse(_baseUrl);
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((s) => s.isNotEmpty),
        ...path.split('/').where((s) => s.isNotEmpty),
      ],
    );
  }
}
