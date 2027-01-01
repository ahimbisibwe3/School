part of 'router_guard.dart';

String? _entryGuard(AuthProvider auth, StudentProvider student) {
  if (auth.isResolving) return null;

  if (auth.resolvedRole != null && auth.resolvedRole!.isStaff) {
    return staffHomeFor(auth.resolvedRole!);
  }

  if (auth.resolvedRole == UserRole.tutor) {
    if (auth.isUsableTutorSession) return AppRoutes.tutorDashboard;
    return AppRoutes.tutorAccountInactive;
  }

  // A restored student goes straight in; wait while restoring. One who is
  // part-way through the sign-in steps (link, PIN) goes back to them.
  if (!student.isRestoring) {
    if (student.isUsableSession) return AppRoutes.studentDashboard;
    if (student.currentStudent != null) {
      return AppRoutes.studentAccountInactive;
    }
    if (student.isStudentAccount) return AppRoutes.studentStart;
  }

  return null;
}

String? _staffLoginGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (auth.isUsableStaffSession) return staffHomeFor(auth.resolvedRole!);
  return null;
}

String? _directorGuard(AuthProvider auth) {
  if (auth.isResolving) return null;
  if (!auth.isUsableStaffSession) return AppRoutes.staffLogin;
  final role = auth.resolvedRole!;
  if (role != UserRole.director) return staffHomeFor(role);
  return null;
}
