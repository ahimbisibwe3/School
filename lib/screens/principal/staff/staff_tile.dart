import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/staff_account.dart';
import '../../../widgets/profile/profile_avatar.dart';

class StaffTile extends StatelessWidget {
  final StaffAccount staff;
  final bool busy;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onRoles;
  final VoidCallback onToggleStatus;
  final VoidCallback onResendInvite;

  /// Gives them a new access code (lost phone or code). Active staff only.
  final VoidCallback? onIssueCode;

  const StaffTile({super.key, 
    required this.staff,
    required this.busy,
    required this.canManage,
    required this.onEdit,
    required this.onRoles,
    required this.onToggleStatus,
    required this.onResendInvite,
    this.onIssueCode,
  });

  @override
  Widget build(BuildContext context) {
    final toggleLabel = staff.isActive ? 'Suspend' : 'Reactivate';

    // Show roles so empty ones stand out.
    var rolesNote = '';
    if (staff.role == UserRole.staffMember) {
      rolesNote = staff.roles.isEmpty
          ? ' · No roles'
          : ' · ${staff.roles.map((r) => r.label).join(', ')}';
    }

    return ListTile(
      title: Text(staff.name),
      subtitle: Text(
        '${staff.email}\n${staff.positionLabel}$rolesNote'
        '${staff.isActive ? '' : ' · Suspended'}',
      ),
      isThreeLine: true,
      leading: staff.isActive
          ? ProfileAvatar(uid: staff.id, name: staff.name)
          : const AppIcon(AppIcons.prohibited, color: AppColors.error),
      trailing: busy
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : !canManage
              ? null
              : PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'roles') onRoles();
                    if (value == 'toggle') onToggleStatus();
                    if (value == 'invite') onResendInvite();
                    if (value == 'code') onIssueCode?.call();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit details'),
                    ),
                    if (staff.role == UserRole.staffMember)
                      const PopupMenuItem(
                        value: 'roles',
                        child: Text('Roles'),
                      ),
                    // Only the Directors suspend the Deputy.
                    if (staff.role != UserRole.deputyPrincipal)
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(toggleLabel),
                      ),
                    const PopupMenuItem(
                      value: 'invite',
                      child: Text('Resend invite'),
                    ),
                    if (staff.isActive && onIssueCode != null)
                      const PopupMenuItem(
                        value: 'code',
                        child: Text('New access code'),
                      ),
                  ],
                ),
    );
  }
}
