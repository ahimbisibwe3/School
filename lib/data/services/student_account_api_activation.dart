part of 'student_account_api.dart';

/// A student's login details: the emails and username on the account, and the
/// phone the Registrar holds. Never a password or a code.
typedef StudentLoginDetails = ({
  String registrarEmail,
  String aliasEmail,
  String username,
  String phone,
});

/// What issuing a code gives the Registrar: the code (shown once), when it
/// expires, the single-use link to send and the student's phone on file.
typedef ActivationIssued = ({
  String code,
  DateTime expiresAt,
  String link,
  String phone,
});

/// The calls of the activation-code sign-in. The first three need no
/// sign-in (the student has none yet); the rest use the signed-in account.
extension StudentAccountActivationCalls on StudentAccountApi {
  /// Creates the student's sign-in from the admission number, full names and
  /// the one-time code on the admission form, and the password they chose.
  /// Returns the email to sign in with right away. A mismatch is one generic
  /// 403 that never says which part was wrong.
  Future<String> activate({
    required String admissionNumber,
    required String fullNames,
    required String code,
    required String password,
  }) async {
    final data = await _send(
      'POST',
      '/student/activate',
      body: {
        'admissionNumber': admissionNumber,
        'fullNames': fullNames,
        'code': code,
        'password': password,
      },
      signedIn: false,
    );
    return data['email'] as String;
  }

  /// Turns a username or an admission number into the email to sign in with.
  /// The account's email comes back only when [password] is right for it.
  Future<String> resolveLogin(String identifier, String password) async {
    final data = await _send(
      'POST',
      '/student/login/resolve',
      body: {'identifier': identifier, 'password': password},
      signedIn: false,
    );
    return data['email'] as String;
  }

  /// A parent or guardian: admission number, the student's full names and the
  /// student's password. Returns a custom token for a read-only session.
  Future<String> guardianSession({
    required String admissionNumber,
    required String fullNames,
    required String password,
  }) async {
    final data = await _send(
      'POST',
      '/student/guardian/session',
      body: {
        'admissionNumber': admissionNumber,
        'fullNames': fullNames,
        'password': password,
      },
      signedIn: false,
    );
    return data['token'] as String;
  }
}
