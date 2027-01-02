import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/tutor_provider.dart';
import '../../../widgets/staff/notice_drawer_widgets.dart' show DrawerMenuButton;
import '../../../widgets/common/confirm_identity.dart';
import '../../../widgets/common/privacy_tile.dart';
import '../../../widgets/device/biometric_tile.dart';
import '../../../widgets/device/reminder_settings_tile.dart';
import '../../../widgets/device/delete_account_tile.dart';
import '../../../widgets/device/device_access_tiles.dart';
import '../../../widgets/device/my_account_tile.dart';
import '../../../widgets/tutor/tutor_drawer.dart';
import '../../../widgets/profile/profile_avatar.dart';

part 'tutor_settings_screen_say.dart';

/// Tutor settings: account details, log out, and resigning.
class TutorSettingsScreen extends StatefulWidget {
  const TutorSettingsScreen({super.key});

  @override
  State<TutorSettingsScreen> createState() => _TutorSettingsScreenState();
}

class _TutorSettingsScreenState extends State<TutorSettingsScreen> {
  final _tutorProvider = TutorProvider();

  @override
  void dispose() {
    _tutorProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tutor = auth.tutorAccount;
    final tutorId = auth.firebaseUser?.uid;

    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Settings'),
      ),
      drawer: const TutorDrawer(current: TutorDrawerPage.settings),
      body: ListView(
        children: [
          if (tutor != null)
            ListTile(
              leading: ProfileAvatar(uid: tutor.id, name: tutor.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.tutorProfile),
              title: Text(tutor.name),
              subtitle: Text('Tutor\n${tutor.email}'),
              isThreeLine: true,
            ),
          const Divider(),
          const DeviceAccessTiles(),
          const ReminderSettingsTile(),
          const BiometricTile(),
          const Divider(),
          const PrivacyTile(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: _logOut,
          ),
          const Divider(),
          if (tutorId != null)
            MyAccountTile(
              actions: [
                ListTile(
                  leading: const Icon(Icons.exit_to_app, color: Colors.red),
                  title: const Text(
                    'Terminate my account',
                    style: TextStyle(color: Colors.red),
                  ),
                  subtitle:
                      const Text('Resign. Your files pass to the school.'),
                  onTap: () => _resign(tutorId),
                ),
                const DeleteAccountTile(),
              ],
            ),
        ],
      ),
    );
  }
}
