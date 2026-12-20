import 'dart:async';

import '../../../widgets/common/confirm_identity.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/repositories/registration_repository.dart';
import '../../../data/services/access_cleanup.dart';
import '../../../widgets/device/issue_access_code.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/repositories/staff_position_repository.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'staff_tile.dart';
import 'add_staff_dialog.dart';
import 'edit_staff_dialog.dart';
import 'positions_dialog.dart';
import 'roles_dialog.dart';

part 'principal_staff_actions.dart';
part 'principal_staff_screen_viewer_is_principal.dart';

/// Staff management for Principal level. Only the Principal manages the Deputy.
/// Rules re-check every write.
class PrincipalStaffScreen extends StatefulWidget {
  const PrincipalStaffScreen({super.key});

  @override
  State<PrincipalStaffScreen> createState() => _PrincipalStaffScreenState();
}

class _PrincipalStaffScreenState extends State<PrincipalStaffScreen> {
  final _repository = StaffRepository();
  final _positionRepository = StaffPositionRepository();
  String? _busyId;

  @override
  void initState() {
    super.initState();
    // "Add staff" or "Positions" picked from another screen's drawer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (DrawerActions.take('addStaff')) {
        _addStaff();
      } else if (DrawerActions.take('positions')) {
        _managePositions();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Staff'),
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
        onAddStaff: _addStaff,
        onPositions: _managePositions,
      ),
      floatingActionButton: _viewerIsPrincipal
          ? FloatingActionButton.extended(
              onPressed: _addStaff,
              icon: const Icon(Icons.person_add),
              label: const Text('Add staff'),
            )
          : null,
      body: StreamBuilder<List<StaffAccount>>(
        stream: _repository.watchAllStaff(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();

          final staff = sortedByRank([
            for (final s in snapshot.data!)
              if (s.status != StaffStatus.terminated) s,
          ]);
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: staff.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) => StaffTile(
              staff: staff[i],
              busy: _busyId == staff[i].id,
              canManage: _canManage(staff[i]),
              onEdit: () => _editStaff(staff[i]),
              onRoles: () => _editRoles(staff[i]),
              onToggleStatus: () => _toggleStatus(staff[i]),
              onResendInvite: () => _resendInvite(staff[i]),
              onIssueCode: () => issueAccessCodeFor(
                context,
                uid: staff[i].id,
                name: staff[i].name,
              ),
            ),
          );
        },
      ),
    );
  }
}
