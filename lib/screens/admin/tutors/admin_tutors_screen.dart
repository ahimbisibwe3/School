import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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
import '../../../widgets/staff/tutor_directory.dart';
import '../../../widgets/common/overflow_menu.dart';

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
          OverflowMenu([
            if (access.canAssignTutors)
              OverflowAction(
                'Departed tutors',
                () => context.push(AppRoutes.registrarDepartedTutors),
              ),
            if (access.canOpenArchive)
              OverflowAction(
                'Archive',
                () => context.push(AppRoutes.principalArchive),
              ),
          ]),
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
          final tutors = [
            for (final t in snapshot.data ?? const <TutorAccount>[])
              if (t.status != AccountStatus.terminated) t,
          ];
          if (tutors.isEmpty) {
            return const AppEmptyState(
              icon: Icons.school_outlined,
              title: 'No tutors yet',
              message: 'Tutors will appear here once they register.',
            );
          }

          return TutorDirectory(
            tutors: tutors,
            rowBuilder: (row) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TutorTile(tutor: row.tutor, tutorProvider: _tutorProvider),
                if (row.subjects.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      row.subjects,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
