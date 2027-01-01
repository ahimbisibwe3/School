part of 'student_account_section.dart';

extension StudentAccountSectionLogin on StudentAccountSection {
  /// Issues a code. A student who already has an account gets a 409, and then
  /// the Registrar must confirm a reset (which cuts the old account off).
  Future<void> _issueCode(BuildContext context, {num? interviewScore}) async {
    final messenger = ScaffoldMessenger.of(context);
    final api = StudentAccountApi();
    try {
      ActivationIssued issued;
      try {
        issued = await api.issueActivationCode(admissionNumber);
      } on StudentAccountFailure catch (e) {
        if (e.status != 409) rethrow;
        if (!senior) {
          messenger.showSnackBar(const SnackBar(
            content: Text(
              'This student already has an account. Ask the Registrar to '
              'reset it.',
            ),
          ));
          return;
        }
        if (!context.mounted || !await _confirmReset(context)) return;
        issued = await api.issueActivationCode(admissionNumber, reset: true);
      }
      if (context.mounted) {
        await _showCode(context, issued, interviewScore: interviewScore);
      }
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

  /// The code is shown once, with the ways to send the admission-form link.
  Future<void> _showCode(
    BuildContext context,
    ActivationIssued issued, {
    num? interviewScore,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: _ActivationCodeDialog(
          admissionNumber,
          issued,
          interviewScore: interviewScore,
        ),
      ),
    );
  }
}
