part of 'student_account_api.dart';

extension StudentAccountStaffCalls on StudentAccountApi {
  /// Director or Principal. Empty lists mean every student.
  Future<void> sendStudentNotice({
    required String requestId,
    required String title,
    required String body,
    required List<String> programmes,
    required List<int> years,
  }) async {
    await _send('POST', '/student/notices', body: {
      'requestId': requestId,
      'title': title,
      'body': body,
      'programmes': programmes,
      'years': years,
    });
  }

  /// Registrar or Principal level.
  Future<void> unlink(String admissionNumber) async {
    await _send('POST', '/student/unlink',
        body: {'admissionNumber': admissionNumber});
  }

  /// Registrar or Principal level.
  Future<void> relink(String admissionNumber, String newAdmissionNumber) async {
    await _send('POST', '/student/relink', body: {
      'admissionNumber': admissionNumber,
      'newAdmissionNumber': newAdmissionNumber,
    });
  }

  Future<void> resetDevice(String deviceCode) async {
    await _send('POST', '/account/kind/reset',
        body: {'deviceCode': deviceCode});
  }
}
