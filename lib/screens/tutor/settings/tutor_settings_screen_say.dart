part of 'tutor_settings_screen.dart';

extension _TutorSettingsScreenStateSay on _TutorSettingsScreenState {
  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _logOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to continue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().signOut();
    // go, not push: nobody can go back into the app after logging out.
    if (mounted) context.go(AppRoutes.roleSelect);
  }

  Future<void> _resign(String tutorId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Terminate your account?'),
        content: const Text(
          'You lose access as a tutor and your files pass to the school. '
          'Only the Principal or Deputy can reinstate you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Terminate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!await confirmIdentity(context,
        action: 'terminate your account', allowBiometric: true)) {
      return;
    }
    try {
      await _tutorProvider.selfTerminate(tutorId);
      // The router redirects.
    } on AppFailure catch (e) {
      _say(e.message);
    }
  }
}
