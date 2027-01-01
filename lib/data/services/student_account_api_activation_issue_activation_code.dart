part of 'student_account_api.dart';

extension StudentAccountActivationCallsIssueActivationCode on StudentAccountApi {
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
