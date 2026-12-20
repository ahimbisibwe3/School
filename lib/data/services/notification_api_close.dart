part of 'notification_api.dart';

extension NotificationApiClose on NotificationApi {
  void close() => _client.close();

  Future<List<NotificationRecipient>> recipients() async {
    final response = await _client.get(
      _uri('/notifications/recipients'),
      headers: await _headers(),
    );
    final data = _decode(response);
    return [
      for (final recipient in data['recipients'] as List)
        NotificationRecipient.fromJson(recipient as Map<String, dynamic>),
    ];
  }

  Future<void> registerDevice(String token) async {
    final platform = switch (Platform.operatingSystem) {
      'android' => 'android',
      'ios' => 'ios',
      'macos' => 'macos',
      _ => throw const UnknownFailure('Push notifications are unavailable.'),
    };
    await _post('/notifications/devices', {
      'token': token,
      'platform': platform,
    });
  }

  Future<void> unregisterDevice(String token) async {
    final response = await _client.delete(
      _uri('/notifications/devices'),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'token': token}),
    );
    _decode(response);
  }

  Future<String> send({
    required String requestId,
    required String toUid,
    required String title,
    required String body,
    required bool sensitive,
  }) async {
    final data = await _post('/notifications', {
      'requestId': requestId,
      'toUid': toUid,
      'title': title,
      'body': body,
      'sensitive': sensitive,
    });
    return data['id'] as String;
  }

  /// Tells the other Directors about a key event. [proposalId] names the
  /// record it happened to: a termination or leader replacement proposal, or
  /// the other Director for a handover or removal. The Worker checks it.
  Future<void> directorEvent({
    required String event,
    required String proposalId,
  }) async {
    await _post('/notifications/director-events', {
      'event': event,
      'proposalId': proposalId,
    });
  }

  /// Announces a request, a decision or a staff application.
  Future<void> approvalEvent(String event, String id) async {
    await _post('/notifications/approval-events', {'event': event, 'id': id});
  }

  Uri _uri(String path) {
    if (_baseUrl.isEmpty) {
      throw const UnknownFailure('Notifications are not configured in this build.');
    }
    final base = Uri.parse(_baseUrl);
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((segment) => segment.isNotEmpty),
        ...path.split('/').where((segment) => segment.isNotEmpty),
      ],
    );
  }
}
