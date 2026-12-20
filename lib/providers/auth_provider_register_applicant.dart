// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'auth_provider.dart';

extension AuthProviderRegisterApplicant on AuthProvider {
  /// Creates the sign-in and the application, then emails a verification
  /// link. The auth listener waits until the application exists.
  Future<void> registerApplicant({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String position,
    required String description,
    required bool isOther,
  }) async {
    _lastError = null;
    _selectedDoor = null;
    if (StaffApplication.isSeniorTitle(position)) {
      const failure = UnknownFailure(
        'That position cannot be applied for. The Principal adds it.',
      );
      _lastError = failure;
      notifyListeners();
      throw failure;
    }
    _registering = true;
    var created = false;
    try {
      await _accountLock.check('staff');
      final user = await _authService.registerWithEmail(
        email: email.trim(),
        password: password,
      );
      created = true;
      await _accountLock.record('staff', mustSucceed: true);
      await _applicationRepository.create(
        user.uid,
        StaffApplication.toNewRecord(
          name: name,
          email: email,
          phone: phone,
          position: position,
          description: description,
          isOther: isOther,
        ),
      );
      try {
        await _authService.sendEmailVerification();
      } catch (_) {
        // The waiting screen has a Resend button.
      }
    } on AppFailure catch (e) {
      if (created) await _undoRegistration();
      _lastError = e;
      notifyListeners();
      rethrow;
    } catch (_) {
      if (created) await _undoRegistration();
      const failure = UnknownFailure(
        'Could not send your application. Check your internet and try again.',
      );
      _lastError = failure;
      notifyListeners();
      throw failure;
    } finally {
      _registering = false;
    }
    await _onAuthStateChanged(_firebaseUser);
  }
}
