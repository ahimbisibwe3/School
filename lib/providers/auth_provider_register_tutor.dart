// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'auth_provider.dart';

extension AuthProviderRegisterTutor on AuthProvider {
  /// Creates the sign-in and a pending tutor record, then resolves the role.
  Future<void> registerTutor({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _lastError = null;
    _selectedDoor = null;
    // Like registerApplicant: hold the auth listener until the record exists,
    // or it would find nothing and sign the new person out.
    _registering = true;
    try {
      await _accountLock.check('staff');
      await _tutorRepository.registerTutor(
        beforeRecord: () => _accountLock.record('staff', mustSucceed: true),
        name: name,
        email: email,
        phone: phone,
        password: password,
      );
    } on AppFailure catch (e) {
      _registering = false;
      if (_authService.currentUser != null) await _undoRegistration();
      _lastError = e;
      notifyListeners();
      rethrow;
    } catch (_) {
      _registering = false;
      if (_authService.currentUser != null) await _undoRegistration();
      const failure = UnknownFailure(
        'Could not send your registration. Check your internet and try again.',
      );
      _lastError = failure;
      notifyListeners();
      throw failure;
    }
    _registering = false;
    await _onAuthStateChanged(_firebaseUser);
  }
}
