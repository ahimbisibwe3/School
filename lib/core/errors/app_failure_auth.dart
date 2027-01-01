part of 'app_failure.dart';

class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure()
      : super('Incorrect email or password. Please try again.');
}

class AccountSuspendedFailure extends AuthFailure {
  const AccountSuspendedFailure()
      : super('This account has been suspended. Please contact the Principal or Registrar.');
}

class AccountTerminatedFailure extends AuthFailure {
  const AccountTerminatedFailure()
      : super('This account has been terminated.');
}

/// A staff-management action (create, suspend, reactivate, invite) failed.
class StaffManagementFailure extends AppFailure {
  const StaffManagementFailure(super.message);
}

// --- Student lookup ---

/// A student (or guardian) whose course was terminated: the account is blocked
/// completely. The Worker says the same words.
class StudentBlockedFailure extends AppFailure {
  static const text = 'Account blocked. Contact administration.';
  const StudentBlockedFailure() : super(text);
}
