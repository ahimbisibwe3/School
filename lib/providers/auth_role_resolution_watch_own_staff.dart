// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'auth_provider.dart';

extension AuthRoleResolutionWatchOwnStaff on AuthProvider {
  void _watchOwnStaff(String uid) {
    _staffWatch = _staffRepository.watchStaffById(uid).listen((latest) {
      if (latest == null || _staffAccount == null || _staffAccount!.id != uid) {
        return;
      }
      if (!latest.isActive) {
        _rejectSession(const AccountSuspendedFailure());
        return;
      }
      _staffAccount = latest;
      notifyListeners();
    }, onError: (_) {});
  }

  /// Live own record: approval lets a pending tutor in at once, and a removed
  /// record (a rejected registration) ends the session.
  void _watchOwnTutor(String uid) {
    _tutorWatch = _tutorRepository.watchTutorById(uid).listen((latest) {
      if (_tutorAccount == null || _tutorAccount!.id != uid) return;
      if (latest == null) {
        _rejectSession(const UnknownFailure(
          'This registration was not approved. Contact the school Principal.',
        ));
        return;
      }
      _tutorAccount = latest;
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

  Future<void> _rejectSession(AppFailure failure) async {
    _errorAfterSignOut = failure;
    _lastError = failure;
    await _authService.signOut();
  }
}
