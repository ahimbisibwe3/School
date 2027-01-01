// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'auth_provider.dart';

/// The steps of [AuthRoleResolution._onAuthStateChanged], in order.
extension AuthRoleSteps on AuthProvider {
  Future<void> _clearSession() async {
    await _staffWatch?.cancel();
    _staffWatch = null;
    await _tutorWatch?.cancel();
    _tutorWatch = null;
    await _applicationWatch?.cancel();
    _applicationWatch = null;
    _application = null;
    _staffAccount = null;
    _tutorAccount = null;
    _resolvedRole = null;
    _awaitingRegistration = false;
    _studentAccount = false;
    _guardianOfId = null;
    _guardianName = '';
  }

  /// The staff record (a tutor is staff too), then a waiting application.
  Future<void> _findAccount(User user, bool restored) async {
    final staff = await _staffRepository.getStaffById(
      user.uid,
      cacheFirst: restored,
    );
    if (staff != null) {
      if (staff.isActive && staff.isTutorOnly) {
        // A tutor who moved into staff signs in as a tutor; the staff record
        // is the one that decides.
        _tutorAccount = TutorAccount.fromStaff(staff);
        _resolvedRole = UserRole.tutor;
        _watchOwnTutorStaff(user.uid);
      } else if (staff.isActive) {
        _staffAccount = staff;
        _resolvedRole = staff.role;
        _watchOwnStaff(user.uid);
      } else {
        await _rejectSession(const AccountSuspendedFailure());
      }
    } else {
      final application = await _applicationRepository.getById(user.uid);
      if (application != null) {
        _application = application;
        _watchOwnApplication(user.uid);
      }
    }
  }

  Future<void> _settleUnknownAccount(
    User user,
    LoginDoor? door,
    bool viaGoogle,
  ) async {
    // Auth user with no record: sign out and explain, or it loops at login.
    // A Google sign-in while registration is open continues into Create
    // account instead.
    if (_resolvedRole == null && _application == null && _lastError == null) {
      // A student never falls into the staff or tutor flows: the Student
      // door, or an account that already has a student link, goes to the
      // student steps instead.
      final guardian = await _loadGuardianClaims(user);
      if (guardian ||
          door == LoginDoor.student ||
          await _hasStudentLink(user.uid)) {
        _studentAccount = true;
      } else if (viaGoogle && await _registrationOpen()) {
        _awaitingRegistration = true;
      } else {
        await _rejectSession(
          const UnknownFailure(
            'No account found for these credentials. Contact the school '
            'Principal if this is a mistake.',
          ),
        );
      }
    }
  }
}
