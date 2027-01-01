part of 'router_guard.dart';

String? _noticesGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession && !auth.isUsableTutorSession) {
    return AppRoutes.roleSelect;
  }
  return null;
}

String? _settingsGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  return null;
}

String? _assistantsGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  final role = auth.resolvedRole!;
  if (!StaffAccess(role).canSuspendAssistants) return staffHomeFor(role);
  return null;
}

String? _progressGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  final role = auth.resolvedRole!;
  final access =
      StaffAccess(role, roles: auth.staffAccount?.roles ?? const []);
  if (!access.canSeeTeachingProgress) return staffHomeFor(role);
  return null;
}

String? _stockGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  final role = auth.resolvedRole!;
  final access =
      StaffAccess(role, roles: auth.staffAccount?.roles ?? const []);
  if (!access.canSeeDrugStock) return staffHomeFor(role);
  return null;
}

String? _staffHomeGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  final role = auth.resolvedRole!;
  if (role != UserRole.staffMember) return staffHomeFor(role);
  return null;
}

/// The Principal and the Deputy reach the notice screen from Notices.
String? _principalNoticeGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  final role = auth.resolvedRole!;
  if (role == UserRole.principal || role == UserRole.deputyPrincipal) {
    return null;
  }
  return _staffHomeGuard(auth);
}
