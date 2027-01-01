// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'student_provider.dart';

extension StudentProviderRecheck on StudentProvider {
  /// For a student or guardian who already has the app open: asks again
  /// whether the account is still allowed. The rules refuse a terminated
  /// student's record, so a refusal here moves them straight to the blocked
  /// screen instead of leaving them with ordinary errors until they reopen the
  /// app. No connection or any other failure concludes nothing.
  Future<void> recheckAccess() async {
    if (_stage != StudentStage.active || _busy || _checkingAccess) return;
    final student = _currentStudent;
    if (student == null) return;
    _checkingAccess = true;
    try {
      if (_guardianOfId != null) {
        await _students.getForSession(_guardianOfId!);
      } else {
        await _students.findForSession(student.admissionNumber);
      }
    } on StudentBlockedFailure {
      _currentStudent = null;
      _show(StudentStage.blocked);
    } catch (_) {
      // Offline, or some other error: nothing to conclude.
    } finally {
      _checkingAccess = false;
    }
  }

  // ---------------------------------------------------------------- Actions

  void retry() {
    if (_uid != null) _resolve();
  }

  /// Welcome to the form.
  void startClaim() {
    if (_stage != StudentStage.welcome) return;
    _show(StudentStage.claim);
  }

  /// Back to Welcome from the form. Nothing changes.
  void cancelClaim() {
    if (_stage != StudentStage.claim) return;
    _show(StudentStage.welcome);
  }

  /// Links the signed-in account with the admission number, full names and the
  /// one-time activation code. A mismatch is one generic message.
  Future<void> submitLink({
    required String admissionNumber,
    required String fullNames,
    required String code,
  }) async {
    final formatError = AdmissionNumber.basicError(admissionNumber);
    if (formatError != null) {
      _lastError = UnknownFailure(formatError);
      notifyListeners();
      return;
    }
    await _guarded(() async {
      await _api.linkAccount(
        admissionNumber: admissionNumber.trim(),
        fullNames: fullNames.trim(),
        code: code.trim(),
      );
      await _refreshToken();
      await _resolve();
    });
  }
}
