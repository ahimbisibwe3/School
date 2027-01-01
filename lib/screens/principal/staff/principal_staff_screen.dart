import 'dart:async';

import '../../../widgets/common/confirm_identity.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/repositories/registration_repository.dart';
import '../../../data/services/access_cleanup.dart';
import '../../../widgets/device/issue_access_code.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/models/staff_group.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'staff_tile.dart';
import 'add_staff_dialog.dart';
import 'edit_staff_dialog.dart';

part 'principal_staff_actions.dart';
part 'principal_staff_screen_viewer_is_principal.dart';

/// Staff management for Principal level, in a tab per group (Directors,
/// Principal, Tutors, Registrar side, Bursar side, other staff). It is staff
/// matters only. Only the Principal manages the Deputy.
/// Rules re-check every write.
class PrincipalStaffScreen extends StatefulWidget {
  const PrincipalStaffScreen({super.key});

  @override
  State<PrincipalStaffScreen> createState() => _PrincipalStaffScreenState();
}

class _PrincipalStaffScreenState extends State<PrincipalStaffScreen> {
  final _repository = StaffRepository();
  String? _busyId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StaffAccount>>(
      stream: _repository.watchAllStaff(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _frame(
            body: AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _frame(body: const AppLoadingIndicator());
        }

        // Terminated staff are in the Archive.
        final groups = StaffGroup.split(sortedByRank([
          for (final s in snapshot.data!)
            if (s.status != StaffStatus.terminated) s,
        ]));
        return DefaultTabController(
          length: StaffGroup.values.length,
          child: _frame(
            tabs: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                for (final g in StaffGroup.values)
                  Tab(text: '${g.label} (${groups[g]!.length})'),
              ],
            ),
            body: TabBarView(
              children: [
                for (final g in StaffGroup.values) _groupList(groups[g]!),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _frame({required Widget body, PreferredSizeWidget? tabs}) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('All staff'),
        bottom: tabs,
        actions: [
          IconButton(
            icon: const Icon(Icons.archive),
            tooltip: 'Archive',
            onPressed: () => context.push(AppRoutes.principalArchive),
          ),
        ],
      ),
      drawer: appDrawer(
        context,
        current: 'staff',
      ),
      floatingActionButton: _viewerIsPrincipal
          ? FloatingActionButton.extended(
              onPressed: _addStaff,
              icon: const AppIcon(AppIcons.staffAdd),
              label: const Text('Add staff'),
            )
          : null,
      body: body,
    );
  }

  Widget _groupList(List<StaffAccount> staff) {
    if (staff.isEmpty) {
      return const Center(child: Text('Nobody here yet.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: staff.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) => StaffTile(
        staff: staff[i],
        busy: _busyId == staff[i].id,
        canManage: _canManage(staff[i]),
        onEdit: () => _editStaff(staff[i]),
        onToggleStatus: () => _toggleStatus(staff[i]),
        onResendInvite: () => _resendInvite(staff[i]),
        onIssueCode: () => issueAccessCodeFor(
          context,
          uid: staff[i].id,
          name: staff[i].name,
        ),
      ),
    );
  }
}
