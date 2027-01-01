part of 'student_account_api.dart';

extension StudentAccountAccountCalls on StudentAccountApi {
  /// A signed-in account (Google, or an email) takes the student's number
  /// with the same three checks.
  Future<void> linkAccount({
    required String admissionNumber,
    required String fullNames,
    required String code,
  }) async {
    await _send(
      'POST',
      '/student/link',
      body: {
        'admissionNumber': admissionNumber,
        'fullNames': fullNames,
        'code': code,
      },
    );
  }

  /// 4 to 20 letters, numbers or dots; unique; changeable every 30 days.
  Future<void> setUsername(String username) async {
    await _send('POST', '/student/username', body: {'username': username});
  }
}
