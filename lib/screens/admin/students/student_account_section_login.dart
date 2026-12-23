part of 'student_account_section.dart';

extension StudentAccountSectionLogin on StudentAccountSection {
  /// Issues a code. A student who already has an account gets a 409, and then
  /// the Registrar must confirm a reset (which cuts the old account off).
  Future<void> _issueCode(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final api = StudentAccountApi();
    try {
      ActivationIssued issued;
      try {
        issued = await api.issueActivationCode(admissionNumber);
      } on StudentAccountFailure catch (e) {
        if (e.status != 409) rethrow;
        if (!context.mounted || !await _confirmReset(context)) return;
        issued = await api.issueActivationCode(admissionNumber, reset: true);
      }
      if (context.mounted) await _showCode(context, issued);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      api.close();
    }
  }

  Future<bool> _confirmReset(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset this account?'),
        content: const Text(
          'This student already has an account. Resetting signs them out '
          'everywhere, stops any parent or guardian session, and issues a new '
          'code. The student activates again with it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    return sure == true;
  }

  /// After the Registrar corrected the email on the student's record (for
  /// example it was disabled), the account's sign-in email follows it.
  Future<void> _syncEmail(BuildContext context) => _run(
    context,
    'The sign-in email now matches the email on the student\u2019s record.',
    (api) => api.syncRegistrarEmail(admissionNumber),
  );

  Future<void> _block(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Block this account?'),
        content: const Text(
          'The student and any parent or guardian are signed out and cannot '
          'sign in. Issue a new activation code to let the student back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await _run(
      context,
      'Account blocked.',
      (api) => api.blockAccount(admissionNumber),
    );
  }

  /// The code is shown once, with the ways to send the admission-form link.
  Future<void> _showCode(BuildContext context, ActivationIssued issued) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: _ActivationCodeDialog(admissionNumber, issued),
      ),
    );
  }
}
