part of 'device_access_api.dart';

extension DeviceAccessApiDelete on DeviceAccessApi {
  /// A plain staff member or tutor asks to delete their own account. It keeps
  /// working for 30 days, then the Worker erases the login and personal
  /// details; the school keeps its records. Returns that date. Needs a
  /// sign-in from the last five minutes (see [refreshSignIn]).
  Future<DateTime> requestAccountDeletion() async {
    final data = await _send('POST', '/account/delete-request');
    return DateTime.parse(data['dueAt'] as String).toLocal();
  }

  /// Changes their mind within the 30 days.
  Future<void> cancelAccountDeletion() async {
    await _send('POST', '/account/delete-cancel');
  }

  /// The erase date of a pending request, or null.
  Future<DateTime?> accountDeletionDueAt() async {
    final data = await _send('POST', '/account/delete-status');
    final due = data['dueAt'] as String?;
    return due == null ? null : DateTime.parse(due).toLocal();
  }
}
