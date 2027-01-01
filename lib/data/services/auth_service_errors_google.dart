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

bool _isGoogleCancel(Object e) =>
    e is PlatformException &&
    (e.code == 'sign_in_canceled' ||
        RegExp(r'ApiException:\s*12501\b').hasMatch(e.message ?? ''));
