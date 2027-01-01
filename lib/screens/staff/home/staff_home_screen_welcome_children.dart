part of 'staff_home_screen.dart';

extension _StaffHomeWelcomeChildren on _StaffHomeScreenState {
  List<Widget> _welcomeChildren(BuildContext context, StaffAccount? staff) {
    return [
      Center(
        child: Image.asset(
          'assets/icons/app_icon.png',
          height: 120,
          errorBuilder: (_, __, ___) => const AppIcon(AppIcons.hospital,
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

  /// A custom position with no role: a line on what they usually send. The
  /// options themselves are in the side drawer only.
  List<Widget> _customStaffWelcome(BuildContext context, String? position) => [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            positionWelcome(position),
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted(context),
          ),
        ),
      ];
}
