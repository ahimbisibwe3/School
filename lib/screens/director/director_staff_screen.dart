import 'dart:async';

import '../../widgets/common/confirm_identity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/staff_account.dart';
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
import 'staff_terminations_card.dart';
import 'tell_directors.dart';
import '../../widgets/profile/profile_avatar.dart';

part 'director_staff_screen_snack.dart';
part 'director_staff_screen_terminate_tutor.dart';
part 'director_staff_screen_staff_list.dart';
part 'director_staff_screen_tutor_list.dart';
part 'director_staff_screen_tutor_rows.dart';

/// Every staff member and tutor, for the Directors. Any Director suspends or
/// reactivates; only the Leading Director terminates other staff or reinstates.
/// The Registrar and the Bursar leave only when every Director approves. The
/// Principal and the Deputy are handled on "Principal", and the
/// Directors on "Directors".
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
  late final _tutors = _tutorRepository.watchAllTutors();
  String? _busyId;

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().staffAccount;
    final leading = me?.isLeadingDirector ?? false;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: const DrawerMenuButton(),
          title: const Text('Staff and tutors'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Staff'),
              Tab(text: 'Tutors'),
            ],
          ),
        ),
        drawer: directorDrawer(context, current: 'staff'),
        body: StreamBuilder<List<StaffAccount>>(
          stream: _staff,
          builder: (context, staff) => StreamBuilder<List<TutorAccount>>(
            stream: _tutors,
            builder: (context, tutors) {
              if (staff.hasError || tutors.hasError) {
                return const Center(child: Text('Could not load. Try again.'));
              }
              if (!staff.hasData || !tutors.hasData) {
                return const AppLoadingIndicator();
              }
              return TabBarView(
                children: [
                  // Everyone, tutors included.
                  _staffList(staff.data!, leading, me?.id),
                  _tutorList(tutors.data!, leading),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
