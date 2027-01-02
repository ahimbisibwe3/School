import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/staff_access.dart';
import '../../providers/auth_provider.dart';
import '../../screens/reminders/reminders_screen.dart';
import 'drawer_accordion.dart';
import 'drawer_models.dart';
import 'notice_drawer_widgets.dart';
import '../profile/profile_avatar.dart';
import '../../core/constants/user_role.dart';
import '../../data/models/staff_account.dart';

export 'drawer_accordion.dart';
export 'drawer_models.dart';
export 'notice_drawer_widgets.dart' show DrawerMenuButton;

/// Drawer: user, sections, Home, Settings.
class StaffDrawer extends StatelessWidget {
  final List<DrawerSection> sections;

  /// The section that starts open.
  final String? openSection;

  /// False on the home screen itself.
  final bool showHome;

  /// Notices is the last row of the list instead of the top row.
  final bool noticesLast;

  const StaffDrawer({
    super.key,
    required this.sections,
    this.openSection,
    this.showHome = true,
    this.noticesLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final staff = auth.staffAccount;
    final home = StaffAccess(auth.resolvedRole).homeRoute;

    // Close the drawer first, then act.
    void run(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.primary,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 20,
              20,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProfileAvatar(
                  uid: staff?.id,
                  name: staff?.name ?? '',
                  radius: 28,
                ),
                const SizedBox(height: 12),
                Text(
                  staff?.name ?? 'Signed in',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (staff != null)
                  Text(
                    staff.positionLabel,
                    style: const TextStyle(color: Colors.white70),
                  ),
              ],
            ),
          ),
          if (!noticesLast) ...[
            NoticesDrawerTile(onAct: run),
            const Divider(height: 1),
          ],
          Expanded(
            child: DrawerAccordion(
              sections: sections,
              initiallyOpen: openSection,
              onAct: run,
              footer: noticesLast ? [NoticesDrawerTile(onAct: run)] : const [],
            ),
          ),
          const Divider(height: 1),
          if (showHome)
            ListTile(
              leading: const AppIcon(AppIcons.house),
              title: const Text('Home'),
              onTap: () => run(() => context.go(home)),
            ),
          // Directors have their own Profile row above.
          if (auth.resolvedRole != UserRole.director)
            ListTile(
              leading: const AppIcon(AppIcons.businessman),
              title: const Text('Profile'),
              onTap: () => run(() => context.push(AppRoutes.staffProfile)),
            ),
          ListTile(
            leading: const Icon(Icons.alarm),
            title: const Text('Reminders'),
            onTap: () {
              final navigator = Navigator.of(context);
              navigator.pop();
              RemindersScreen.open(navigator.context);
            },
          ),
          ListTile(
            leading: const AppIcon(AppIcons.gear),
            title: const Text('Settings'),
            onTap: () => run(() => context.push(AppRoutes.staffSettings)),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}
