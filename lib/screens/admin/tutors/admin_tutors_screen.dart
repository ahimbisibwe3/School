import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/staff_access.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/tutor_account.dart';
import '../../../providers/tutor_provider.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'tutor_tile.dart';

/// Tutor list: Principal level approves new registrations; the
/// Registrar assigns and suspends; Principal level also terminates.
class AdminTutorsScreen extends StatefulWidget {
  const AdminTutorsScreen({super.key});

  @override
  State<AdminTutorsScreen> createState() => _AdminTutorsScreenState();
}

class _AdminTutorsScreenState extends State<AdminTutorsScreen> {
  final _tutorProvider = TutorProvider();

  @override
  Widget build(BuildContext context) {
    final access = StaffAccess.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Tutors'),
        actions: [
          if (access.canAssignTutors)
            IconButton(
              icon: const AppIcon(AppIcons.checkBoxWithCheck),
              tooltip: 'Departed tutors',
              onPressed: () =>
                  context.push(AppRoutes.registrarDepartedTutors),
            ),
          if (access.canOpenArchive)
            IconButton(
              icon: const Icon(Icons.archive),
              tooltip: 'Archive',
              onPressed: () => context.push(AppRoutes.principalArchive),
            ),
        ],
      ),
      drawer: basicDrawer(context, title: 'Tutors'),
      body: StreamBuilder<List<TutorAccount>>(
        stream: _tutorProvider.watchAllTutors(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingIndicator();
          }
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }

          // Terminated tutors are in the Archive.
          // Pending registrations come first.
          final tutors = [
            for (final t in snapshot.data ?? const <TutorAccount>[])
              if (t.status != AccountStatus.terminated) t,
          ]..sort((a, b) => (b.isPending ? 1 : 0) - (a.isPending ? 1 : 0));
          if (tutors.isEmpty) {
            return const AppEmptyState(
              icon: Icons.school_outlined,
              title: 'No tutors yet',
              message: 'Tutors will appear here once they register.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: tutors.length,
            itemBuilder: (context, index) {
              return TutorTile(
                tutor: tutors[index],
                tutorProvider: _tutorProvider,
              );
            },
          );
        },
      ),
    );
  }
}
