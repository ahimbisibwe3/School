part of 'router_guard.dart';

String? _tutorGuard(String path, AuthProvider auth) {
  if (path == AppRoutes.tutorAccountInactive) return null;

  if (auth.isResolving) return null;

  // Tutors sign in at the one staff entry.
  if (auth.resolvedRole != UserRole.tutor) {
    return AppRoutes.staffLogin;
  }

  if (!auth.isUsableTutorSession) {
    return AppRoutes.tutorAccountInactive;
  }

  return null;
}

String? _studentGuard(String path, AuthProvider auth, StudentProvider student, bool isStudentStartRoute) {
  if (isStudentStartRoute) {
    // A finished student must leave the sign-in steps, or its spinner never
    // ends.
    if (student.isRestoring) return null;
    if (student.isUsableSession) return AppRoutes.studentDashboard;
    if (student.currentStudent != null) {
      // Signed in, but suspended or terminated: not usable, so explain why.
      return AppRoutes.studentAccountInactive;
    }
    return null;
  }
  if (path == AppRoutes.studentAccountInactive) return null;
  if (path == AppRoutes.studentSettings) {
    // Stays open for inactive sessions so they can be cleared.
    return null;
  }

  // Wait while the saved session is restored.
  if (student.isRestoring) return null;

  if (!student.isUsableSession) {
    // No usable session: the sign-in steps.
    return AppRoutes.studentStart;
  }

  return null;
}
