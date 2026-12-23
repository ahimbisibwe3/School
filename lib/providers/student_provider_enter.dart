// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'student_provider.dart';

extension StudentProviderEnter on StudentProvider {
  /// Linked: read the link and the student record, then open the app.
  Future<void> _enter(int run, {bool cacheFirst = false}) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final link = await _links.getOwn(uid, cacheFirst: cacheFirst);
      if (run != _run) return;
      if (link == null) {
        if (cacheFirst) {
          // Offline and nothing saved on this phone: do not claim the
          // account is unlinked.
          _show(
            StudentStage.error,
            error: const UnknownFailure(
              'Could not reach the school server. Check your internet.',
            ),
          );
        } else {
          // The Registrar unlinked or reset this account: back to the start.
          _show(StudentStage.welcome);
        }
        return;
      }
      final record = await _students.findByAdmissionNumber(link.admissionNumber);
      if (run != _run) return;
      if (record == null) {
        _show(
          StudentStage.error,
          error: const UnknownFailure(
            'Your student record could not be found. Contact the Registrar.',
          ),
        );
        return;
      }
      _currentStudent = record;
      _show(StudentStage.active);
    } catch (e) {
      if (run != _run) return;
      _show(StudentStage.error, error: _failure(e));
    }
  }

  /// A parent or guardian: no link and nothing to claim, just the student's
  /// record. The rules end this the moment the student's account is reset or
  /// blocked, and the screens only read.
  Future<void> _enterGuardian(int run) async {
    try {
      final record = await _students.getById(_guardianOfId!);
      if (run != _run) return;
      if (record == null) {
        _show(
          StudentStage.error,
          error: const UnknownFailure(
            'This access has ended. Ask the student for their details, or '
            'contact the Registrar.',
          ),
        );
        return;
      }
      _currentStudent = record;
      _show(StudentStage.active);
    } catch (e) {
      if (run != _run) return;
      _show(StudentStage.error, error: _failure(e));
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
