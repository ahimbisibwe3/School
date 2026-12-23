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

  /// A custom position with no role: what they can do. Send a notice to
  /// students, or post to the Public Space as every staff member can.
  List<Widget> _customStaffActions(
    BuildContext context,
    StaffAccess access, {
    String? position,
  }) {
    Widget action(IconData icon, String title, String subtitle, String route) {
      return Card(
        child: ListTile(
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(route),
        ),
      );
    }

    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          positionWelcome(position),
          textAlign: TextAlign.center,
          style: AppTypography.bodyMuted(context),
        ),
      ),
      action(
        Icons.campaign_outlined,
        'Notice to students',
        'To a class, a set or one student. Type it or upload a file.',
        AppRoutes.staffStudentNotice,
      ),
      if (access.isNurse)
        action(
          Icons.medication_outlined,
          'Drug stock',
          'Keep the stock; the Principal, Deputy and Bursar are told of stock-outs.',
          AppRoutes.drugStock,
        ),
      action(
        Icons.mail_outline,
        'Message the office',
        'To the Principal, the Deputy, the Registrar or the Bursar.',
        AppRoutes.notificationCompose,
      ),
      action(
        Icons.public,
        'Public Space',
        'Post for everyone, as usual.',
        AppRoutes.publicHome,
      ),
    ];
  }
}
