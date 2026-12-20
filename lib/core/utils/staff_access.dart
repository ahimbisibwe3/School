import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../data/models/pending_action.dart';
import '../../providers/auth_provider.dart';
import '../constants/staff_roles.dart';
import '../constants/user_role.dart';
import '../router/app_routes.dart';

part 'staff_access_is_principal_level.dart';
part 'staff_access_can_approve_tutors.dart';

/// What this staff member can open. Navigation only; the rules enforce access.
class StaffAccess {
  final UserRole? role;

  /// Granted roles (custom positions only).
  final List<StaffRole> roles;

  const StaffAccess(this.role, {this.roles = const []});

  factory StaffAccess.of(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return StaffAccess(auth.resolvedRole, roles: auth.staffAccount?.roles ?? const []);
  }
}
