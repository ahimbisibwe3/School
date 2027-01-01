import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import '../../widgets/common/confirm_identity.dart';
import 'package:provider/provider.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/principal_termination.dart';
import '../../data/models/staff_account.dart';
import '../../data/models/termination.dart';
import '../../data/repositories/deputy_action_repository.dart';
import '../../data/repositories/leadership_repository.dart';
import '../../data/repositories/principal_action_repository.dart';
import '../../data/repositories/staff_repository.dart';
import '../../data/repositories/staff_termination_repository.dart';
import '../../data/services/access_cleanup.dart';
import '../../data/services/notification_api.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/device/issue_access_code.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import '../../widgets/staff/terminate_dialog.dart';
import 'confirm_dialog.dart';
import 'deputy_termination_card.dart';
import 'invite_dialog.dart';
import 'leader_replacement_card.dart';
import 'replacement_dialog.dart';
import 'staff_terminations_card.dart';
import 'tell_directors.dart';

part 'director_people_screen_invite.dart';
part 'director_people_screen_menu.dart';
part 'director_people_screen_principal_execute.dart';
part 'director_people_screen_principal_tell.dart';
part 'director_people_screen_rows.dart';
part 'director_people_screen_invite_more.dart';

/// The Directors, or (with [principal]) the Principal and the Deputy. Each
/// page invites only its own people. The Leading Director invites, removes
/// and reinstates Directors and hands over; the other Directors can replace
/// a lost leader (Directors page only). The Principal page also holds the
/// Principal's suspend, reinstate, access code and termination (in the menu
/// on his row), with the Directors' approvals and the Deputy's termination.
class DirectorPeopleScreen extends StatefulWidget {
  final bool principal;

  /// True when shown as a tab of the staff screen, which already has the app
  /// bar and drawer.
  final bool embedded;

  const DirectorPeopleScreen({
    super.key,
    required this.principal,
    this.embedded = false,
  });

  @override
  State<DirectorPeopleScreen> createState() => _DirectorPeopleScreenState();
}

class _DirectorPeopleScreenState extends State<DirectorPeopleScreen> {
  final _repository = StaffRepository();
  final _leadership = LeadershipRepository();
  final _terminations = StaffTerminationRepository();
  final _actions = PrincipalActionRepository();
  final _deputyActions = DeputyActionRepository();
  late final _proposal = _actions.watchOpen();
  late final _roster = _actions.watchRoster();
  bool _busy = false;
  late final Stream<List<StaffAccount>> _people =
      _repository.watchDirectorsAndPrincipal();

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().staffAccount;
    final canInvite = me?.isLeadingDirector ?? false;
    return StreamBuilder<PrincipalTermination?>(
      stream: widget.principal ? _proposal : const Stream.empty(),
      builder: (context, open) => StreamBuilder<List<StaffAccount>>(
      stream: _people,
      builder: (context, snapshot) {
        final people = [
          for (final s in snapshot.data ?? const <StaffAccount>[])
            if (s.status != StaffStatus.terminated) s,
        ]..sort((a, b) {
            int rank(StaffAccount s) => s.isLeadingDirector
                ? 0
                : s.role == UserRole.director
                    ? 1
                    : 2;
            final byRank = rank(a).compareTo(rank(b));
            return byRank != 0 ? byRank : a.name.compareTo(b.name);
          });
        final removed = [
          for (final s in snapshot.data ?? const <StaffAccount>[])
            if (s.role == UserRole.director &&
                s.status == StaffStatus.terminated)
              s,
        ];
        final hasPrincipal = people.any((s) => s.role == UserRole.principal);
        final hasDeputy =
            people.any((s) => s.role == UserRole.deputyPrincipal);
        final invitable = _invitable(hasPrincipal, hasDeputy);
        // The Principal page lists the Principal and the Deputy.
        final shown = [
          for (final s in people)
            if ((s.role != UserRole.director) == widget.principal) s,
        ];
        return Scaffold(
          appBar: widget.embedded
              ? null
              : AppBar(
                  leading: const DrawerMenuButton(),
                  title: Text(widget.principal ? 'Principal' : 'Directors'),
                ),
          drawer: widget.embedded
              ? null
              : directorDrawer(context, current: 'directors'),
          floatingActionButton:
              canInvite && snapshot.hasData && invitable.isNotEmpty
              ? FloatingActionButton.extended(
                  // Two of these can be on screen while a tab is swiped.
                  heroTag: widget.principal ? 'invitePrincipal' : 'inviteDirector',
                  onPressed: () => _invite(invitable),
                  icon: const AppIcon(AppIcons.personAdd),
                  label: const Text('Invite'),
                )
              : null,
          body: snapshot.hasError
              ? const AppErrorDisplay(
                  failure: UnknownFailure('Could not load the list.'),
                )
              : !snapshot.hasData
                  ? const AppLoadingIndicator()
                  : ListView(
                      children: _peopleRows(
                          me, canInvite, people, shown, removed, open.data),
                    ),
        );
      },
      ),
    );
  }
}
