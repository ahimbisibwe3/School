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

  /// Asks to delete the student's own app account. It keeps working for 30
  /// days, then the login and what the student added are erased; the school
  /// keeps the student's records. Returns the erase date. Needs a sign-in
  /// from the last five minutes.
  Future<DateTime> requestDeletion() async {
    final data = await _send('POST', '/student/delete-request');
    return DateTime.parse(data['dueAt'] as String).toLocal();
  }

  /// Changes their mind within the 30 days.
  Future<void> cancelDeletion() async {
    await _send('POST', '/student/delete-cancel');
  }
}
