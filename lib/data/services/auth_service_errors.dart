part of 'auth_service.dart';

/// Plain-language message for a Firebase Auth error code. Unknown codes keep
/// Firebase's own text and add the code, so the exact cause is never hidden.
AuthFailure firebaseAuthFailure(String code, String? message) {
  switch (code) {
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'INVALID_LOGIN_CREDENTIALS':
      return const InvalidCredentialsFailure();
    case 'account-exists-with-different-credential':
      return const AuthFailure(
        'This email already has a password. Sign in with your password '
        'first, or use "Forgot password".',
      );
    case 'network-request-failed':
      return const AuthFailure(
        'No internet connection. Connect and try again.',
      );
    case 'invalid-email':
      return const AuthFailure('Enter a valid email address.');
    case 'user-disabled':
      return const AuthFailure(
        'This account has been disabled. Contact the Principal or Registrar.',
      );
    case 'too-many-requests':
      return const AuthFailure(
        'Too many attempts. Wait a few minutes and try again.',
      );
    case 'email-already-in-use':
      return const AuthFailure(
        'An account with this email already exists. Sign in instead.',
      );
    case 'weak-password':
      return const AuthFailure(
        'That password is too weak. Use at least 6 characters.',
      );
    case 'operation-not-allowed':
      return const AuthFailure(
        'This sign-in method is turned off in Firebase Authentication '
        '(operation-not-allowed).',
      );
    case 'requires-recent-login':
      return const AuthFailure(
        'For security, sign in again and then retry. (requires-recent-login)',
      );
    case 'credential-already-in-use':
      return const AuthFailure(
        'That sign-in is already linked to another account.',
      );
    case 'invalid-api-key':
    case 'api-key-not-valid':
    case 'app-not-authorized':
      return AuthFailure(
        'This app build is not authorised for the Firebase project ($code). '
        'Ask the developer to check google-services.json and the signing key.',
      );
    default:
      return AuthFailure('${message ?? 'Authentication failed.'} ($code)');
  }
}
