// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'auth_provider.dart';

extension AuthProviderSignInWithGoogle on AuthProvider {
  /// Same door as [signIn]. Closing the Google picker is not an error.
  Future<void> signInWithGoogle({
    LoginDoor? door,
  }) async {
    _lastError = null;
    _errorAfterSignOut = null;
    _selectedDoor = door;
    _viaGoogle = true;
    try {
      final user = await _authService.signInWithGoogle();
      if (user == null) {
        _selectedDoor = null;
        _viaGoogle = false;
      }
    } on AppFailure catch (e) {
      _selectedDoor = null;
      _viaGoogle = false;
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  /// For first-run setup: choose an account first, register, then sign in.
  Future<AuthCredential?> pickGoogleCredential() =>
      _authService.pickGoogleCredential();

  Future<void> signInWithCredential(
    AuthCredential credential, {
    LoginDoor? door,
  }) async {
    _lastError = null;
    _errorAfterSignOut = null;
    _selectedDoor = door;
    try {
      await _authService.signInWithCredential(credential);
    } on AppFailure catch (e) {
      _selectedDoor = null;
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    _lastError = null;
    _errorAfterSignOut = null;
    _selectedDoor = null;
    _viaGoogle = false;
    notifyListeners();
    await signOutSteps(_authService, uid: _firebaseUser?.uid);
  }

  /// Clear old errors on user navigation to login only, not in initState
  /// (redirects need the error).
  void clearError() {
    _lastError = null;
    _errorAfterSignOut = null;
    notifyListeners();
  }
}
