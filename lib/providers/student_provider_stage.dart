// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'student_provider.dart';

extension StudentProviderStage on StudentProvider {
  StudentStage get stage => _stage;

  AppFailure? get lastError => _lastError;

  /// A request is running; disable the buttons.
  bool get isBusy => _busy;

  /// True until the first answer about who is signed in; show loading.
  bool get isRestoring => _isRestoring;

  /// Signed in as a student and not yet through every step.
  bool get isStudentAccount => _stage != StudentStage.signedOut;

  StudentRecord? get currentStudent => _currentStudent;

  bool get hasActiveSession => _currentStudent != null;

  /// Linked and enrolled. Check this, not just [hasActiveSession].
  bool get isUsableSession =>
      _stage == StudentStage.active &&
      _currentStudent != null &&
      _currentStudent!.isEnrolled;

  /// Follows the sign-in. Call once; the listener is removed on dispose.
  void bindTo(AuthProvider auth) {
    _auth?.removeListener(_onAuthChanged);
    _auth = auth;
    auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  void _onAuthChanged() {
    final auth = _auth;
    if (auth == null) return;
    syncAccount(
      uid: auth.firebaseUser?.uid,
      isStudentAccount: auth.isStudentAccount,
      // A guardian's token has no email to verify.
      emailVerified:
          auth.isGuardian || (auth.firebaseUser?.emailVerified ?? true),
      resolving: auth.isResolving,
      guardianOfId: auth.guardianOfId,
    );
  }

  void _reset() {
    _run++;
    _uid = null;
    _guardianOfId = null;
    _emailVerified = true;
    _stage = StudentStage.signedOut;
    _currentStudent = null;
    _lastError = null;
    _busy = false;
    _isRestoring = false;
    notifyListeners();
  }
}
