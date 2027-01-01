// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'auth_provider.dart';

extension AuthRoleResolutionWatchOwnStaff on AuthProvider {
  void _watchOwnStaff(String uid) {
    _staffWatch = _staffRepository.watchStaffById(uid).listen((latest) {
      if (latest == null || _staffAccount == null || _staffAccount!.id != uid) {
        return;
      }
      if (!latest.isActive) {
        _rejectSession(_endedSession(latest));
        return;
      }
      _staffAccount = latest;
      notifyListeners();
    }, onError: (_) {});
  }

  /// A tutor who moved into staff: the staff record is live. Losing the
  /// account (suspended, terminated, resigned) ends the session at once, and a
  /// change of roles resolves again so the person lands in the right place.
  void _watchOwnTutorStaff(String uid) {
    _tutorWatch = _staffRepository.watchStaffById(uid).listen((latest) {
      if (_tutorAccount == null || _tutorAccount!.id != uid) return;
      if (latest == null) return;
      if (!latest.isActive) {
        _rejectSession(_endedSession(latest));
        return;
      }
      if (!latest.isTutorOnly) {
        _onAuthStateChanged(_firebaseUser);
        return;
      }
      _tutorAccount = TutorAccount.fromStaff(latest);
      notifyListeners();
    }, onError: (_) {});
  }

  /// Live own application: approval (the application goes) lets the person in
  /// by resolving again; a change such as a rejection shows at once.
  void _watchOwnApplication(String uid) {
    _applicationWatch = _applicationRepository.watchById(uid).listen((latest) {
      if (_application == null || _application!.id != uid) return;
      if (latest == null) {
        _onAuthStateChanged(_firebaseUser);
        return;
      }
      _application = latest;
      notifyListeners();
    }, onError: (_) {});
  }

  /// Why a staff session ended: a resignation is not a suspension.
  AppFailure _endedSession(StaffAccount latest) =>
      latest.termination?.reason == TerminationReason.resigned
          ? const UnknownFailure('You have resigned. Your account is closed.')
          : const AccountSuspendedFailure();

  Future<void> _rejectSession(AppFailure failure) async {
    _errorAfterSignOut = failure;
    _lastError = failure;
    await _authService.signOut();
  }
}
