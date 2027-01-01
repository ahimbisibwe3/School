part of 'student_account_api.dart';

extension StudentAccountExtraCalls on StudentAccountApi {
  /// The signed-in student's notices, newest first.
  Future<List<Map<String, dynamic>>> studentNotices() async {
    final data = await _send('GET', '/student/notices');
    return (data['notices'] as List).cast<Map<String, dynamic>>();
  }

  /// Asked before an account exists, so no token is sent.
  Future<void> checkKind({required String deviceId, required String kind}) async {
    await _send('POST', '/account/kind/check',
        body: {'deviceId': deviceId, 'kind': kind}, signedIn: false);
  }

  Future<void> recordKind({required String deviceId, required String kind}) async {
    await _send('POST', '/account/kind',
        body: {'deviceId': deviceId, 'kind': kind});
  }
}
