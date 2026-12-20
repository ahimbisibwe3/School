part of 'auth_service.dart';

extension AuthServiceSession on AuthService {
  /// Emails the signed-in person a link to confirm their address.
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    try {
      await _auth.currentUser?.sendEmailVerification(settings);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        throw const AuthFailure(
          'Too many emails sent. Wait a few minutes and try again.',
        );
      }
      throw _mapFirebaseAuthException(e);
    }
  }

  /// True once the signed-in person has used the emailed link. Refreshes the
  /// sign-in token too, so the database rules see the change.
  Future<bool> refreshEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
      final fresh = _auth.currentUser;
      if (fresh == null || !fresh.emailVerified) return false;
      await fresh.getIdToken(true);
      return true;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// True when the signed-in account uses a password (not Google), so a
  /// recent sign-in is proved by typing it.
  bool get signedInWithPassword =>
      _auth.currentUser?.providerData.any((p) => p.providerId == 'password') ??
      false;

  /// Proves the signed-in person is here now: their password, or the Google
  /// picker. The new sign-in token then carries a fresh `auth_time`, which the
  /// Worker asks for before a PIN change. False if the Google picker was
  /// closed without choosing.
  Future<bool> reauthenticate({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Please sign in again.');
    }
    try {
      final AuthCredential credential;
      if (signedInWithPassword) {
        if (password == null || password.isEmpty || user.email == null) {
          throw const InvalidCredentialsFailure();
        }
        credential = EmailAuthProvider.credential(
          email: user.email!,
          password: password,
        );
      } else {
        final picked = await pickGoogleCredential();
        if (picked == null) return false;
        credential = picked;
      }
      await user.reauthenticateWithCredential(credential);
      await user.getIdToken(true);
      return true;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Removes the sign-in just made, when registration could not finish.
  Future<void> deleteCurrentUser() async {
    try {
      await _auth.currentUser?.delete();
    } catch (_) {
      // Best effort; the caller signs out next.
    }
  }
}
