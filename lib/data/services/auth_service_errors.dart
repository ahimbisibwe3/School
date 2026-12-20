part of 'auth_service.dart';

/// Turns whatever the Google sign-in plugin threw into a message that names
/// the real problem, so a setup mistake is not reported as "no internet".
/// Returns null when the person simply closed the account picker.
AuthFailure? googleSignInFailure(Object error) {
  if (error is AuthFailure) return error;

  if (error is PlatformException) {
    final code = error.code;
    final detail = error.message ?? '';
    if (code == 'sign_in_canceled') return null;
    if (code == 'network_error') {
      return const AuthFailure(
        'Google could not be reached. Check your internet connection and '
        'try again. (Google error: network_error)',
      );
    }
    // The Android plugin puts the Play Services status code in the message,
    // e.g. "com.google.android.gms.common.api.ApiException: 10: ".
    final match = RegExp(r'ApiException:\s*(\d+)').firstMatch(detail);
    final status = match == null ? null : int.tryParse(match.group(1)!);
    if (status != null) return _googleStatusFailure(status);
    return AuthFailure(
      'Google sign-in failed ($code${detail.isEmpty ? '' : ': $detail'}).',
    );
  }

  if (error is MissingPluginException) {
    return const AuthFailure(
      'Google sign-in is not available in this build of the app. '
      'Reinstall the latest version.',
    );
  }

  return AuthFailure(
    'Google sign-in failed unexpectedly (${error.runtimeType}): $error',
  );
}

AuthFailure _googleStatusFailure(int status) {
  switch (status) {
    case 12501:
      // Closed the picker; treated like a cancel by the caller.
      return const AuthFailure('Google sign-in was cancelled.');
    case 10:
      return const AuthFailure(
        'This app build is not registered with Google (error 10). Its '
        'signing key SHA-1 is missing from the Firebase project, or the app '
        'was signed with a different key. Ask the developer to add this '
        'build\'s SHA-1 in Firebase and update google-services.json.',
      );
    case 12500:
      return const AuthFailure(
        'Google sign-in is not set up correctly (error 12500). Check that '
        'Google sign-in is enabled in Firebase Authentication and that the '
        'support email is set on the project.',
      );
    case 7:
      return const AuthFailure(
        'Google could not be reached. Check your internet connection and '
        'try again. (Google error 7)',
      );
    case 8:
      return const AuthFailure(
        'Google Play services had an internal error (error 8). Try again, '
        'or update Google Play services.',
      );
    case 12502:
      return const AuthFailure(
        'A Google sign-in is already in progress (error 12502). Wait a '
        'moment and try again.',
      );
    case 4:
      return const AuthFailure(
        'Google needs you to add or select an account on this phone '
        '(error 4).',
      );
    case 16:
    case 17:
      return AuthFailure(
        'Google Play services is unavailable or out of date on this phone '
        '(error $status). Update Google Play services and try again.',
      );
    default:
      return AuthFailure('Google sign-in failed (Google error $status).');
  }
}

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
