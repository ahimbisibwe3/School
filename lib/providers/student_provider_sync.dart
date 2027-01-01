// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'student_provider.dart';

extension StudentProviderSync on StudentProvider {
  /// Called with the sign-in's state. Does nothing while the account is still
  /// being resolved, or when nothing changed.
  @visibleForTesting
  void syncAccount({
    required String? uid,
    required bool isStudentAccount,
    bool emailVerified = true,
    bool resolving = false,
    String? guardianOfId,
  }) {
    if (resolving) return;
    if (!isStudentAccount || uid == null) {
      if (_uid != null || _stage != StudentStage.signedOut || _isRestoring) {
        _reset();
      }
      return;
    }
    // A verified address never goes back to unverified: the sign-in's own
    // copy can lag behind a check made here.
    final verified = emailVerified || (uid == _uid && _emailVerified);
    if (uid == _uid &&
        verified == _emailVerified &&
        guardianOfId == _guardianOfId) {
      return;
    }
    _uid = uid;
    _guardianOfId = guardianOfId;
    _emailVerified = verified;
    _resolve();
  }
}
