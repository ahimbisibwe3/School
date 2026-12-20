part of 'router_guard.dart';

String? _officeGuard(String path, AuthProvider auth, bool isPrincipalRoute, bool isBursarRoute) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;

  final role = auth.resolvedRole!;
  // Assistants reach day-to-day screens only.
  final account = auth.staffAccount;
  final bursarAssistant = account?.hasRole(StaffRole.bursarAssistant) ?? false;
  final registrarAssistant =
      account?.hasRole(StaffRole.registrarAssistant) ?? false;
  // The Deputy Principal has the Principal's screens and access.
  final allowed = isPrincipalRoute
      ? role.isPrincipalLevel
      : isBursarRoute
          ? role == UserRole.bursar ||
              (bursarAssistant && !bursarSeniorOnly(path))
          // Registrar and Principal level (view); Bursar side may read
          // student bio.
          : role == UserRole.registrar ||
              role.isPrincipalLevel ||
              (registrarAssistant && registrarAssistantMay(path)) ||
              (path == AppRoutes.registrarStudentBio &&
                  (role == UserRole.bursar || bursarAssistant));

  // Wrong section: go to own home.
  if (!allowed) return staffHomeFor(role);

  return _registrarOnlyRedirect(path, role, registrarAssistant);
}
