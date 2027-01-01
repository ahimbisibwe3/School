part of 'student_account_section.dart';

extension _StudentAccountSectionLoginMore on StudentAccountSection {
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
}
