// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'auth_provider.dart';

extension AuthProviderReapply on AuthProvider {
  /// A rejected applicant corrects their details and applies again.
  Future<void> reapply({
    required String name,
    required String phone,
    required String position,
    required String description,
  }) async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return;
    await _applicationRepository.reapply(
      uid,
      name: name,
      phone: phone,
      position: position,
      description: description,
      isOther: _application?.isOther ?? false,
    );
  }

  Future<void> resendVerification() => _authService.sendEmailVerification();

  /// Sends a password reset email; works signed in or out.
  Future<void> sendPasswordReset(String email) =>
      _authService.sendPasswordReset(email.trim());

  /// [door]: login used.
  Future<void> signIn({
    required String email,
    required String password,
    LoginDoor? door,
  }) async {
    _lastError = null;
    _errorAfterSignOut = null;
    _selectedDoor = door;
    _viaGoogle = false;
    try {
      await _authService.signInWithEmail(email: email, password: password);
    } on AppFailure catch (e) {
      // The sign-in never happened, so nothing will consume these.
      _selectedDoor = null;
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  /// A parent or guardian: signs in with the Worker's read-only token.
  Future<void> signInGuardian(String token) async {
    _lastError = null;
    _errorAfterSignOut = null;
    _selectedDoor = LoginDoor.student;
    _viaGoogle = false;
    try {
      await _authService.signInWithCustomToken(token);
    } on AppFailure catch (e) {
      _selectedDoor = null;
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  /// A student's new email sign-in, with a verification link. Nothing is
  /// linked to a student number yet: the student steps follow. A failed
  /// verification email is not fatal; the verify screen can send it again.
  Future<void> registerStudentAccount({
    required String email,
    required String password,
  }) async {
    _lastError = null;
    _errorAfterSignOut = null;
    _selectedDoor = LoginDoor.student;
    _viaGoogle = false;
    try {
      await _accountLock.check('student');
      await _authService.registerWithEmail(email: email, password: password);
    } on AppFailure catch (e) {
      _selectedDoor = null;
      _lastError = e;
      notifyListeners();
      rethrow;
    }
    try {
      await _authService.sendEmailVerification();
    } catch (_) {}
  }
}
