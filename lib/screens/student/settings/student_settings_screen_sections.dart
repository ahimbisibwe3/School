part of 'student_settings_screen.dart';

extension _SettingsSections on StudentSettingsScreen {
  List<Widget> _securitySection(BuildContext context) {
    return [
      SettingsSectionLabel(text: 'Sign in'),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Username',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Sign in with a username of your choice, your email or your '
                'admission number. You can change your username once every '
                '30 days.',
                style: AppTypography.caption(context),
              ),
              const SizedBox(height: 12),
              const UsernameButton(),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const AppIcon(AppIcons.identificationCard, size: 18),
                label: const Text('Login details and emails'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StudentLoginDetailsScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _sessionSection(BuildContext context) {
    return [
      // Sign out — the borrowed-phone solution
      SettingsSectionLabel(text: 'Session'),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sign out',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Signs you out and removes downloaded files from this device. '
                'Use it on a shared device.',
                style: AppTypography.caption(context),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                icon: const Icon(Icons.exit_to_app, size: 18),
                label: const Text('Sign out'),
                onPressed: () => _confirmSignOut(context),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
