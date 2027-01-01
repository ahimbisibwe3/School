part of 'auth_provider.dart';

extension AuthRoleStepsLoadGuardianClaims on AuthProvider {
  /// True for a parent or guardian session (custom-token claims). A restored
  /// session has no door, so this is how it is recognised.
  Future<bool> _loadGuardianClaims(User user) async {
    try {
      final claims = (await user.getIdTokenResult()).claims;
      final of = claims?['guardianOf'];
      final id = claims?['guardianOfId'];
      if (of is String && of.isNotEmpty && id is String && id.isNotEmpty) {
        _guardianOfId = id;
        final name = claims?['guardianName'];
        _guardianName = name is String ? name.trim() : '';
        return true;
      }
    } catch (_) {
      // Not a guardian, or the claims cannot be read: an ordinary account.
    }
    _guardianOfId = null;
    _guardianName = '';
    return false;
  }

  /// A fresh sign-in must come in through its own door: staff and tutors at
  /// the Staff login, students at the Student sign-in. Without this a staff
  /// account signs in through the Student door (and the reverse), because the
  /// account is looked up by what it is, not by where it came in. A restored
  /// session has no door and is left alone.
  Future<void> _enforceDoor(LoginDoor? door) async {
    if (door == null || _lastError != null) return;
    final staffSide =
        _resolvedRole != null || _application != null || _awaitingRegistration;
    final AppFailure? wrongDoor;
    if (door == LoginDoor.student && staffSide) {
      wrongDoor = const AuthFailure('Not allowed. Go to the Staff portal.');
    } else if (door == LoginDoor.staff && _studentAccount) {
      wrongDoor = const AuthFailure('Not allowed. Go to the Student portal.');
    } else {
      wrongDoor = null;
    }
    if (wrongDoor == null) return;
    _resolvedRole = null;
    _staffAccount = null;
    _tutorAccount = null;
    _application = null;
    _awaitingRegistration = false;
    _studentAccount = false;
    await _rejectSession(wrongDoor);
  }

  Future<void> _recordDeviceKind(bool restored) async {
    // A fresh sign-in marks this device and account as staff or student,
    // and is refused if either is already the other.
    final kind = _studentAccount
        ? 'student'
        : (_resolvedRole != null ||
              _application != null ||
              _awaitingRegistration)
        ? 'staff'
        : null;
    if (!restored && kind != null) {
      try {
        await _accountLock.record(kind);
      } on AppFailure catch (e) {
        _resolvedRole = null;
        _staffAccount = null;
        _tutorAccount = null;
        _application = null;
        _awaitingRegistration = false;
        _studentAccount = false;
        await _rejectSession(e);
      }
    }
  }
}
