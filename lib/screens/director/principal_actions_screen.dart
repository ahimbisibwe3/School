import 'dart:async';

import '../../widgets/common/confirm_identity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/principal_termination.dart';
import '../../data/models/staff_account.dart';
import '../../data/models/termination.dart';
import '../../data/repositories/principal_action_repository.dart';
import '../../data/repositories/staff_repository.dart';
import '../../data/services/access_cleanup.dart';
import '../../data/services/notification_api.dart';
import '../../core/constants/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/device/issue_access_code.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import '../../widgets/staff/terminate_dialog.dart';
import 'deputy_termination_card.dart';
import 'replacement_dialog.dart';

part 'principal_actions_screen_tell.dart';
part 'principal_actions_screen_execute.dart';

/// Suspend, reinstate or terminate the Principal, and terminate the Deputy;
/// Directors approve here.
class PrincipalActionsScreen extends StatefulWidget {
  const PrincipalActionsScreen({super.key});

  @override
  State<PrincipalActionsScreen> createState() => _PrincipalActionsScreenState();
}

class _PrincipalActionsScreenState extends State<PrincipalActionsScreen> {
  final _staff = StaffRepository();
  final _actions = PrincipalActionRepository();
  late final _people = _staff.watchDirectorsAndPrincipal();
  late final _proposal = _actions.watchOpen();
  late final _roster = _actions.watchRoster();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().staffAccount;
    final leading = me?.isLeadingDirector ?? false;
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Principal and approvals'),
      ),
      drawer: directorDrawer(context, current: 'principal'),
      body: StreamBuilder<List<StaffAccount>>(
        stream: _people,
        builder: (context, people) => StreamBuilder<PrincipalTermination?>(
          stream: _proposal,
          builder: (context, open) => StreamBuilder<List<String>>(
            stream: _roster,
            builder: (context, roster) {
              if (people.hasError || open.hasError || roster.hasError) {
                return const Center(child: Text('Could not load. Try again.'));
              }
              if (!people.hasData ||
                  open.connectionState == ConnectionState.waiting ||
                  !roster.hasData) {
                return const AppLoadingIndicator();
              }
              final principal = people.data!
                  .where((s) =>
                      s.role == UserRole.principal &&
                      s.status != StaffStatus.terminated)
                  .firstOrNull;
              final deputy = people.data!
                  .where((s) =>
                      s.role == UserRole.deputyPrincipal &&
                      s.status != StaffStatus.terminated)
                  .firstOrNull;
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (principal == null)
                    const Text('There is no Principal yet.')
                  else
                    Text('${principal.name}\n${principal.email}'
                        '${principal.isActive ? '' : '\nSuspended'}'),
                  const SizedBox(height: 16),
                  if (principal != null && leading)
                    OutlinedButton(
                      onPressed: _busy ? null : () => _toggle(principal),
                      child: Text(principal.isActive ? 'Suspend' : 'Reinstate'),
                    ),
                  if (principal != null && leading && principal.isActive)
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => issueAccessCodeFor(
                                context,
                                uid: principal.id,
                                name: principal.name,
                              ),
                      child: const Text('New access code'),
                    ),
                  if (open.data != null)
                    ..._proposalWidgets(open.data!, roster.data!, me, leading)
                  else if (principal != null && leading)
                    OutlinedButton(
                      onPressed: _busy ? null : () => _propose(principal),
                      child: const Text('Terminate and replace'),
                    ),
                  DeputyTerminationCard(
                    deputy: deputy,
                    directors: roster.data!,
                    me: me,
                    leading: leading,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
