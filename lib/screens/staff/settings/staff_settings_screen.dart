import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/staff_access.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/confirm_identity.dart';
import '../../../widgets/common/privacy_tile.dart';
import '../../../widgets/device/biometric_tile.dart';
import '../../../widgets/device/delete_account_tile.dart';
import '../../../widgets/device/device_access_tiles.dart';
import '../../../widgets/device/my_account_tile.dart';
import '../../../widgets/device/reset_device_tile.dart';
import '../../verification/auto_verify_tile.dart';
import '../../../widgets/profile/profile_avatar.dart';
import '../../../data/models/pending_action.dart';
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

  /// Resigning: custom-position staff only, the way a tutor does.
  Future<void> _resign(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminate your account?'),
        content: const Text(
          'You lose access to the app. Only the Leading Director can '
          'reinstate you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Terminate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (!await confirmIdentity(context,
        action: 'terminate your account', allowBiometric: true)) {
      return;
    }
    if (!context.mounted) return;
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await auth.resignOwnStaff();
      // The live copy of the record ends the session and the router moves on.
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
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
          if (senior != null && senior != Senior.principal) ...[
            const Divider(),
            AutoVerifyTile(senior: senior),
          ],
          const Divider(),
          const DeviceAccessTiles(),
          const BiometricTile(),
          if (staff != null &&
              (staff.role == UserRole.director ||
                  staff.role == UserRole.registrar ||
                  staff.role.isPrincipalLevel))
            const ResetDeviceTile(),
          const Divider(),
          const PrivacyTile(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () => _logOut(context),
          ),
          // Everyone on the staff but the Directors, Principal, Deputy,
          // Registrar and Bursar can resign here; the rules agree.
          if (staff != null && staff.role == UserRole.staffMember)
            MyAccountTile(
              actions: [
                ListTile(
                  leading: const Icon(Icons.exit_to_app, color: Colors.red),
                  title: const Text(
                    'Terminate my account',
                    style: TextStyle(color: Colors.red),
                  ),
                  subtitle: const Text('Resign. You lose access to the app.'),
                  onTap: () => _resign(context),
                ),
                const DeleteAccountTile(),
              ],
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
