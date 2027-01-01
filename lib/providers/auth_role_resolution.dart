// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'auth_provider.dart';

extension AuthRoleResolution on AuthProvider {
  Future<void> _onAuthStateChanged(User? user) async {
    _firebaseUser = user;
    await _clearSession();

    if (user == null) {
      _lastError = _errorAfterSignOut;
      _errorAfterSignOut = null;
      notifyListeners();
      return;
    }

    // Registering: the application is still being written. Resolve once the
    // registration finishes, or this would sign the new person out.
    if (_registering) return;

    _lastError = null;
    _isResolving = true;
    notifyListeners();

    try {
      // Take the door before any await so it can't leak.
      final door = _selectedDoor;
      _selectedDoor = null;
      final viaGoogle = _viaGoogle;
      _viaGoogle = false;

      // No door means the app restored an earlier session.
      final restored = door == null;

      await _findAccount(user, restored);

      // Back as the person whose records were marked for clearing: keep them.
      if (_resolvedRole != null) await LocalDataCleaner.afterSignIn(user.uid);

      await _settleUnknownAccount(user, door, viaGoogle);

      await _enforceDoor(door);

      await _recordDeviceKind(restored);
    } catch (e) {
      // Surface unexpected errors; offline with nothing saved is not a fault.
      _lastError = e is AppFailure
          ? e
          : e is FirebaseException && e.code == 'unavailable'
              ? const UnknownFailure(
                  'You are offline and nothing is saved on this device yet. '
                  'Connect to the internet once to continue.',
                )
              : UnknownFailure(e.toString());
    } finally {
      _isResolving = false;
      notifyListeners();
    }
  }
}
