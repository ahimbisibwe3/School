part of 'student_account_api.dart';

/// The Worker refused or could not do a student-account request. [status] is
/// the HTTP status: 401 not signed in, 403 details that do not match, 409 a
/// number already linked, 429 too many tries. [status] is 0 when the server
/// could not be reached.
class StudentAccountFailure extends AppFailure {
  final int status;
  const StudentAccountFailure(super.message, this.status);

  bool get isOffline => status == 0;

  /// The Worker refused because the student's course was terminated.
  bool get isBlocked => status == 403 && message == StudentBlockedFailure.text;
}

class StudentAccountStatus {
  final bool linked;

  /// When the student's account will be erased, if they asked for that.
  final DateTime? deletionDueAt;
  const StudentAccountStatus({required this.linked, this.deletionDueAt});
}
