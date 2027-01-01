part of 'auth_service.dart';

extension AuthServiceSignInOther on AuthService {
  Future<User> registerWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// A parent or guardian's read-only session: the Worker's custom token.
  Future<User> signInWithCustomToken(String token) async {
    try {
      final credential = await _auth.signInWithCustomToken(token);
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Shows the account chooser without signing in to Firebase. Null if the
  /// person closed it without choosing. Failures say what actually went wrong.
  Future<AuthCredential?> pickGoogleCredential() async {
    try {
      // Forget the last pick so the account chooser always shows.
      try {
        await _google.signOut();
      } catch (_) {}
      final account = await _google.signIn();
      if (account == null) return null;
      final tokens = await account.authentication;
      if (tokens.idToken == null && tokens.accessToken == null) {
        throw const AuthFailure(
          'Google signed you in but sent no token. The Firebase web client '
          'is missing from google-services.json.',
        );
      }
      return GoogleAuthProvider.credential(
        accessToken: tokens.accessToken,
        idToken: tokens.idToken,
      );
    } catch (e, st) {
      debugPrint('Google sign-in failed: $e\n$st');
      final failure = googleSignInFailure(e);
      if (failure == null || _isGoogleCancel(e)) return null;
      throw failure;
    }
  }

  Future<User?> signInWithCredential(AuthCredential credential) async {
    try {
      final result = await _auth.signInWithCredential(credential);
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }
}

bool _googleSupported() =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
