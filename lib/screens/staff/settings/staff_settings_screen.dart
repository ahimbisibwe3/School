import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/staff_access.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/device/device_access_tiles.dart';
import '../../../widgets/device/reset_device_tile.dart';
import '../../verification/auto_verify_tile.dart';
import '../../../widgets/profile/profile_avatar.dart';
import '../../../data/models/staff_account.dart';

/// Staff settings and log out.
class StaffSettingsScreen extends StatelessWidget {
  const StaffSettingsScreen({super.key});

  Future<void> _logOut(BuildContext context) async {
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
    if (confirmed != true || !context.mounted) return;

    await context.read<AuthProvider>().signOut();
    // go, not push: nobody can go back into the app after logging out.
    if (context.mounted) context.go(AppRoutes.roleSelect);
  }

  @override
  Widget build(BuildContext context) {
    final staff = context.watch<AuthProvider>().staffAccount;

    final senior = StaffAccess.of(context).senior;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (staff != null)
            ListTile(
              leading: ProfileAvatar(uid: staff.id, name: staff.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(staff.role == UserRole.director
                  ? AppRoutes.directorProfile
                  : AppRoutes.staffProfile),
              title: Text(staff.name),
              subtitle: Text('${staff.positionLabel}\n${staff.email}'),
              isThreeLine: true,
            ),
          if (senior != null) ...[
            const Divider(),
            AutoVerifyTile(senior: senior),
          ],
          const Divider(),
          const DeviceAccessTiles(),
          if (staff != null &&
              (staff.role == UserRole.director ||
                  staff.role == UserRole.registrar ||
                  staff.role.isPrincipalLevel))
            const ResetDeviceTile(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () => _logOut(context),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'More settings will appear here.',
              style: AppTypography.caption(context),
            ),
          ),
        ],
      ),
    );
  }
}
