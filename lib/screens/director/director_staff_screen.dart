import 'dart:async';

import '../../widgets/common/confirm_identity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/staff_account.dart';
import '../../data/models/staff_group.dart';
import '../../data/models/termination.dart';
import '../../data/models/tutor_account.dart';
import '../../data/repositories/account_exit_repository.dart';
import '../../data/repositories/staff_repository.dart';
import '../../data/repositories/staff_termination_repository.dart';
import '../../data/repositories/tutor_repository.dart';
import '../../data/services/access_cleanup.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import '../../widgets/staff/terminate_dialog.dart';
import 'confirm_dialog.dart';
import 'director_people_screen.dart';
import 'staff_terminations_card.dart';
import 'tell_directors.dart';
import '../../widgets/profile/profile_avatar.dart';

part 'director_staff_screen_snack.dart';
part 'director_staff_screen_terminate_tutor.dart';
part 'director_staff_screen_staff_list.dart';
part 'director_staff_screen_tutor_rows.dart';

/// Every staff member and tutor, for the Directors, in the same tabs as the
/// Principal's staff screen. Any Director suspends or reactivates; only the
/// Leading Director terminates other staff or reinstates. The Registrar and the
/// Bursar leave only when every Director approves. The Directors and Principal
/// tabs carry their own invites and approvals.
class DirectorStaffScreen extends StatefulWidget {
  const DirectorStaffScreen({super.key});

  @override
  State<DirectorStaffScreen> createState() => _DirectorStaffScreenState();
}

class _DirectorStaffScreenState extends State<DirectorStaffScreen> {
  final _staffRepository = StaffRepository();
  final _tutorRepository = TutorRepository();
  final _exits = AccountExitRepository();
  final _terminations = StaffTerminationRepository();
  late final _staff = _staffRepository.watchAllStaff();
  String? _busyId;

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().staffAccount;
    final leading = me?.isLeadingDirector ?? false;
    return StreamBuilder<List<StaffAccount>>(
      stream: _staff,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <StaffAccount>[];
        // The terminated are listed under their tab, and not counted.
        final groups = StaffGroup.split(sortedByRank([
          for (final s in all)
            if (s.status != StaffStatus.terminated) s,
        ]));
        final gone = StaffGroup.split([
          for (final s in all)
            if (s.status == StaffStatus.terminated) s,
        ]);
        return DefaultTabController(
          length: StaffGroup.values.length,
          child: Scaffold(
            appBar: AppBar(
              leading: const DrawerMenuButton(),
              title: const Text('All staff'),
              bottom: !snapshot.hasData
                  ? null
                  : TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        for (final g in StaffGroup.values)
                          Tab(text: '${g.label} (${groups[g]!.length})'),
                      ],
                    ),
            ),
            drawer: directorDrawer(context, current: 'staff'),
            body: snapshot.hasError
                ? const Center(child: Text('Could not load. Try again.'))
                : !snapshot.hasData
                    ? const AppLoadingIndicator()
                    : TabBarView(
                        children: [
                          for (final g in StaffGroup.values)
                            switch (g) {
                              StaffGroup.directors =>
                                const DirectorPeopleScreen(
                                    principal: false, embedded: true),
                              StaffGroup.principal =>
                                const DirectorPeopleScreen(
                                    principal: true, embedded: true),
                              _ => _groupList(
                                  g, all, groups[g]!, gone[g]!, leading),
                            },
                        ],
                      ),
          ),
        );
      },
    );
  }
}
