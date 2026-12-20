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
    try {
      await StudentTopics.clear().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Sign-out must still succeed.
    }
    try {
      // Offline, this must not hold the sign-out.
      await NotificationService()
          .unregisterDevice()
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Sign-out must still succeed if push-token cleanup is unavailable.
    }
    // Changes saved offline belong to this person's queue: send them before
    // signing out, or keep the saved records if they cannot be sent now.
    final uid = _firebaseUser?.uid;
    final sent = await LocalDataCleaner.pendingWritesSent();
    await _authService.signOut();
    await LocalDataCleaner.afterSignOut(uid: uid, keepRecords: !sent);
  }

  /// Clear old errors on user navigation to login only, not in initState
  /// (redirects need the error).
  void clearError() {
    _lastError = null;
    _errorAfterSignOut = null;
    notifyListeners();
  }
}
