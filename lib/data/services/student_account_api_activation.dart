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
  /// An email comes back unchanged.
  Future<String> resolveLogin(String identifier) async {
    final data = await _send(
      'POST',
      '/student/login/resolve',
      body: {'identifier': identifier},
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

  /// A signed-in account (Google, or an email) takes the student's number
  /// with the same three checks.
  Future<void> linkAccount({
    required String admissionNumber,
    required String fullNames,
    required String code,
  }) async {
    await _send(
      'POST',
      '/student/link',
      body: {
        'admissionNumber': admissionNumber,
        'fullNames': fullNames,
        'code': code,
      },
    );
  }

  /// 4 to 20 letters, numbers or dots; unique; changeable every 30 days.
  Future<void> setUsername(String username) async {
    await _send('POST', '/student/username', body: {'username': username});
  }

  /// Registrar, Principal or Deputy: a one-time activation code for the
  /// admission form (24 hours, works once). [reset] first cuts off the
  /// student's current account (lost device, forgotten password, unauthorised
  /// access). Without it, a student who already has an account gets a 409.
  Future<ActivationIssued> issueActivationCode(
    String admissionNumber, {
    bool reset = false,
  }) async {
    final data = await _send(
      'POST',
      '/student/activation/issue',
      body: {'admissionNumber': admissionNumber, 'reset': reset},
    );
    return (
      code: data['code'] as String,
      expiresAt: DateTime.parse(data['expiresAt'] as String),
      link: data['link'] as String,
      phone: (data['phone'] as String?) ?? '',
    );
  }

  /// Registrar, Principal or Deputy: cuts the account off and issues no code.
  Future<void> blockAccount(String admissionNumber) async {
    await _send(
      'POST',
      '/student/activation/block',
      body: {'admissionNumber': admissionNumber},
    );
  }

  Future<StudentLoginDetails> loginDetails() async {
    final data = await _send('GET', '/student/emails');
    String field(String k) => (data[k] as String?) ?? '';
    return (
      registrarEmail: field('registrarEmail'),
      aliasEmail: field('aliasEmail'),
      username: field('username'),
      phone: field('phone'),
    );
  }

  /// One extra sign-in email. The Registrar's email stays; a new one replaces
  /// an earlier extra one.
  Future<void> addEmail(String email) async {
    await _send('POST', '/student/email/add', body: {'email': email});
  }

  Future<void> removeEmail() async {
    await _send('POST', '/student/email/remove', body: {});
  }

  /// Registrar level: after correcting the email on the student's record, the
  /// account's sign-in email follows it.
  Future<void> syncRegistrarEmail(String admissionNumber) async {
    await _send(
      'POST',
      '/student/email/sync',
      body: {'admissionNumber': admissionNumber},
    );
  }
}
