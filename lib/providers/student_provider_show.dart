// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'student_provider.dart';

extension StudentProviderShow on StudentProvider {
  void _show(StudentStage stage, {AppFailure? error}) {
    _stage = stage;
    _lastError = error;
    _isRestoring = false;
    notifyListeners();
  }

  /// Where does this account stand? Asks the server, then picks the step.
  Future<void> _resolve() async {
    final run = ++_run;
    _currentStudent = null;
    _show(StudentStage.checking);
    if (_guardianOfId != null) {
      await _enterGuardian(run);
      return;
    }
    if (!_emailVerified) {
      _show(StudentStage.verifyEmail);
      return;
    }
    try {
      final status = await _api.status();
      if (run != _run) return;
      if (!status.linked) {
        _show(StudentStage.welcome);
      } else {
        // Linked: the account is the way in.
        await _enter(run);
      }
    } on StudentAccountFailure catch (e) {
      if (run != _run) return;
      // No connection: a link saved on the phone is enough to open what is
      // saved here.
      if (e.isOffline) {
        await _enter(run, cacheFirst: true);
        return;
      }
      if (e.isBlocked) {
        _show(StudentStage.blocked);
        return;
      }
      _show(StudentStage.error, error: e);
    } catch (e) {
      if (run != _run) return;
      _show(StudentStage.error, error: _failure(e));
    }
  }

  AppFailure _failure(Object e) => e is AppFailure
      ? e
      : const UnknownFailure('Something went wrong. Try again.');
}
