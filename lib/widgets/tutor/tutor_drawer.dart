import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../screens/reminders/reminders_screen.dart';
import '../staff/notice_drawer_widgets.dart';
import '../profile/profile_avatar.dart';

part 'tutor_drawer_links.dart';

/// Which tutor screen is open, so the drawer can highlight it.
enum TutorDrawerPage { subjects, settings }

/// The tutor's side drawer: subjects, timetables, Public Space, discipline
/// reports, Notices and Settings. Tutors have no Principal-style sections, so
/// this stays a flat list.
class TutorDrawer extends StatelessWidget {
  final TutorDrawerPage current;

  const TutorDrawer({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    final tutor = context.watch<AuthProvider>().tutorAccount;

    // Close the drawer first, then act.
    void run(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    Widget row(
      IconData icon,
      String label,
      VoidCallback onTap, {
      bool selected = false,
    }) =>
        ListTile(
          leading: Icon(icon),
          title: Text(label),
          selected: selected,
          onTap: () => run(onTap),
        );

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
                  uid: tutor?.id,
                  name: tutor?.name ?? '',
                  radius: 28,
                ),
                const SizedBox(height: 12),
                Text(
                  tutor?.name ?? 'Signed in',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text('Tutor', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ..._links(context, run, row),
              ],
            ),
          ),
          const Divider(height: 1),
          row(
            Icons.settings_outlined,
            'Settings',
            () {
              if (current != TutorDrawerPage.settings) {
                context.push(AppRoutes.tutorSettings);
              }
            },
            selected: current == TutorDrawerPage.settings,
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}
