part of 'device_access_api.dart';

extension DeviceAccessApiDelete on DeviceAccessApi {
  /// A plain staff member or tutor asks to delete their own account. The
  /// account ends now and the Worker erases the login and personal details
  /// after 30 days; the school keeps its records. Returns that date. Needs a
  /// sign-in from the last five minutes (see [refreshSignIn]).
  Future<DateTime> requestAccountDeletion() async {
    final data = await _send('POST', '/account/delete-request');
    return DateTime.parse(data['dueAt'] as String).toLocal();
  }
}
