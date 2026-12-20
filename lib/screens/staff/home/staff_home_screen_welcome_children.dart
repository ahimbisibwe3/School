part of 'staff_home_screen.dart';

extension _StaffHomeWelcomeChildren on _StaffHomeScreenState {
  List<Widget> _welcomeChildren(BuildContext context, StaffAccount? staff) {
    return [
      Center(
        child: Image.asset(
          'assets/icons/app_icon.png',
          height: 120,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.local_hospital,
            size: 96,
            color: AppColors.primary,
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        'Welcome,',
        textAlign: TextAlign.center,
        style: AppTypography.bodyMuted(context),
      ),
      Text(
        staff?.name ?? '',
        textAlign: TextAlign.center,
        style: AppTypography.heading2(context),
      ),
      const SizedBox(height: 32),
    ];
  }

  Widget _noRolesCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No roles assigned yet. '
                'Please contact the administrators.',
                style: AppTypography.body(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
