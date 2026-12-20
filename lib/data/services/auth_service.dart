import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/errors/app_failure.dart';
import 'auth_links.dart';

part 'auth_service_errors.dart';
part 'auth_service_session.dart';

/// Firebase Auth wrapper for staff, tutors and students.
class AuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn? _googleOverride;

  AuthService({FirebaseAuth? auth, GoogleSignIn? google})
    : _auth = auth ?? FirebaseAuth.instance,
      _googleOverride = google;

  // Created on first use, so phones and tests that never use Google don't
  // touch the plugin.
  GoogleSignIn? _googleCache;
  GoogleSignIn get _google =>
      _googleCache ??= _googleOverride ?? GoogleSignIn();

  /// Google sign-in is offered on Android and iOS only.
  static bool get googleSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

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

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      // Windows reports a refused password only as an internal error.
      if (defaultTargetPlatform == TargetPlatform.windows &&
          const {
            'internal-error',
            'unknown-error',
            'unknown',
          }.contains(e.code)) {
        throw const AuthFailure(
          'Incorrect email or password. If both are right, check your '
          'internet connection.',
        );
      }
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

  /// Null if the person closed the Google picker without choosing.
  Future<User?> signInWithGoogle() async {
    final credential = await pickGoogleCredential();
    return credential == null ? null : signInWithCredential(credential);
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

  static bool _isGoogleCancel(Object e) =>
      e is PlatformException &&
      (e.code == 'sign_in_canceled' ||
          RegExp(r'ApiException:\s*12501\b').hasMatch(e.message ?? ''));

  Future<User?> signInWithCredential(AuthCredential credential) async {
    try {
      final result = await _auth.signInWithCredential(credential);
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Emails a reset link. An unknown email looks like success, so the form
  /// cannot be used to find out who has an account.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email,
        actionCodeSettings: authActionSettings(invite: false),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return;
      if (e.code == 'invalid-email') {
        throw const AuthFailure('Enter a valid email address.');
      }
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<void> signOut() async {
    if (googleSupported) {
      try {
        await _google.signOut();
      } catch (_) {
        // Not signed in with Google.
      }
    }
    await _auth.signOut();
  }

  AppFailure _mapFirebaseAuthException(FirebaseAuthException e) =>
      firebaseAuthFailure(e.code, e.message);
}
