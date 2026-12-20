part of 'auth_provider.dart';

extension AuthProviderCompleteGoogleRegistration on AuthProvider {
  /// A Google sign-in with no account finishes Create account here: no
  /// password, and the email is the one Google gave. Staff positions become an
  /// application; Tutor becomes a pending tutor record.
  Future<void> completeGoogleRegistration({
    required String name,
    required String phone,
    required String position,
    required String description,
    required bool isOther,
    required bool asTutor,
  }) async {
    final user = _firebaseUser;
    final email = user?.email;
    if (user == null || email == null || !_awaitingRegistration) {
      throw const UnknownFailure('Please sign in with Google again.');
    }
    if (!asTutor && StaffApplication.isSeniorTitle(position)) {
      throw const UnknownFailure(
        'That position cannot be applied for. The Principal adds it.',
      );
    }
    _lastError = null;
    _registering = true;
    try {
      await _accountLock.record('staff', mustSucceed: true);
      if (asTutor) {
        await _tutorRepository.createPendingTutor(
          uid: user.uid,
          name: name,
          email: email,
          phone: phone,
        );
      } else {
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
        // Google has already confirmed this email, so skip the email step on
        // the waiting screen. If it cannot be marked now, the screen offers it.
        try {
          await checkEmailVerified();
        } catch (_) {}
      }
    } on AppFailure {
      rethrow;
    } catch (_) {
      // The login stays, so they can try again or cancel.
      throw const UnknownFailure(
        'Could not send your registration. Check your internet and try again.',
      );
    } finally {
      _registering = false;
    }
    _awaitingRegistration = false;
    await _onAuthStateChanged(_firebaseUser);
  }

  Future<void> _undoRegistration() async {
    await _authService.deleteCurrentUser();
    await _authService.signOut();
  }

  /// Waiting screen: true once the email is confirmed and recorded.
  Future<bool> checkEmailVerified() async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return false;
    if (_application?.verified == true) return true;
    if (!await _authService.refreshEmailVerified()) return false;
    await _applicationRepository.markVerified(uid);
    return true;
  }
}
