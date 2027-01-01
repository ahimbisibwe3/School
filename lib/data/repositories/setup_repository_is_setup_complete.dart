part of 'setup_repository.dart';

extension SetupRepositoryIsSetupComplete on SetupRepository {
  /// True once set up. A throw means unknown, never "not set up".
  Future<bool> isSetupComplete() async {
    final doc = await _firestore.collection('system').doc('setup').get();
    return doc.exists;
  }

  /// Sends the confirmation link again.
  Future<void> resendDirectorVerification() async {
    final auth = FirebaseAuth.instanceFor(app: await _secondaryApp());
    final user = auth.currentUser;
    if (user == null) {
      throw const StaffManagementFailure(
        'Please sign in with your email and password to continue.',
      );
    }
    try {
      await user.sendEmailVerification(verifyActionSettings());
    } on FirebaseAuthException catch (e) {
      throw StaffManagementFailure(
        e.code == 'too-many-requests'
            ? 'Too many emails sent. Wait a few minutes and try again.'
            : (e.message ?? 'Could not send the email.'),
      );
    }
  }

  /// True once the emailed link has been used. Signs the secondary app out
  /// then, so the caller can sign in on the main app.
  Future<bool> isDirectorEmailConfirmed() async {
    final auth = FirebaseAuth.instanceFor(app: await _secondaryApp());
    final user = auth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
    } on FirebaseAuthException {
      return false;
    }
    if (!(auth.currentUser?.emailVerified ?? false)) return false;
    await auth.signOut();
    return true;
  }

  AppFailure _mapWriteError(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const StaffManagementFailure(
        'This school has already been set up. Ask the Leading Director for '
        'an invite.',
      );
    }
    if (e is FirebaseException && e.code == 'unavailable') {
      return const StaffManagementFailure(
        'No internet connection. Check your connection and try again.',
      );
    }
    return StaffManagementFailure('Setup failed: $e');
  }
}
