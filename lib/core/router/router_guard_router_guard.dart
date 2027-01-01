part of 'router_guard.dart';

String? routerGuard(
  BuildContext context,
  GoRouterState state,
  AuthProvider auth,
  StudentProvider student,
  SetupProvider setup,
) {
  final path = state.matchedLocation;

  // Until the first Director registers, only setup screens (rules agree).
  switch (setup.status) {
    case SetupStatus.checking:
    case SetupStatus.error:
      return path == AppRoutes.setupCheck ? null : AppRoutes.setupCheck;
    case SetupStatus.needsSetup:
      return path == AppRoutes.setup ? null : AppRoutes.setup;
    case SetupStatus.ready:
      if (path == AppRoutes.setup || path == AppRoutes.setupCheck) {
        return AppRoutes.welcome;
      }
  }

  // Signed in with Google and no account yet: finish Create account. The Public
  // Space stays open to read.
  if (auth.needsRegistration) {
    if (path == AppRoutes.staffRegister || path.startsWith('/public')) {
      return null;
    }
    return AppRoutes.staffRegister;
  }

  // Someone whose application is waiting sees only the waiting screen. A tutor
  // who has not been approved is the same. The Public Space stays open to read.
  if (auth.isApplicant || auth.isPendingTutor) {
    if (path == AppRoutes.staffAwaiting || path.startsWith('/public')) {
      return null;
    }
    return AppRoutes.staffAwaiting;
  }
  if (path == AppRoutes.staffAwaiting) {
    return auth.isResolving ? null : AppRoutes.welcome;
  }

  final isEntryRoute = path == AppRoutes.welcome || path == AppRoutes.roleSelect;
  // The login is a "not signed in yet" screen.
  final isStaffLogin = path == AppRoutes.staffLogin;
  final isStaffHomeRoute = path == AppRoutes.staffHome;
  final isDirectorRoute = path.startsWith('/director');
  final isPrincipalRoute = path.startsWith('/principal');
  final isRegistrarRoute = path.startsWith('/registrar');
  final isBursarRoute = path.startsWith('/bursar');
  final isTutorRoute = path.startsWith('/tutor');
  final isStudentRoute = path.startsWith('/student');

  // The student sign-in steps stay open; the rest need a finished session.
  final isStudentStartRoute = path == AppRoutes.studentStart;

  if (isEntryRoute) return _entryGuard(auth, student);

  // --- Staff login ---
  if (isStaffLogin) return _staffLoginGuard(auth);

  // --- Director ---
  if (isDirectorRoute) return _directorGuard(auth);

  // --- Principal, Registrar, Bursar ---
  if (isPrincipalRoute || isRegistrarRoute || isBursarRoute) {
    return _officeGuard(path, auth, isPrincipalRoute, isBursarRoute);
  }

  // --- Notices ---
  if (path == AppRoutes.notices ||
      path == AppRoutes.notificationCompose ||
      path == AppRoutes.myReports ||
      path == AppRoutes.suggestionBox) {
    return _noticesGuard(auth);
  }

  // --- Settings ---
  if (path == AppRoutes.staffSettings ||
      path == AppRoutes.staffProfile ||
      path == AppRoutes.approvals) {
    return _settingsGuard(auth);
  }

  // --- My assistants: the Registrar and the Bursar ---
  if (path == AppRoutes.myAssistants) return _assistantsGuard(auth);

  // --- Drug stock: the Nurse, Principal level, Registrar and Bursar ---
  if (path == AppRoutes.drugStock) return _stockGuard(auth);

  // --- Teaching progress: Principal level, Registrar and his assistants ---
  if (path == AppRoutes.teachingProgress) return _progressGuard(auth);

  // --- Custom-position home and their notice to students ---
  if (path == AppRoutes.staffStudentNotice) return _principalNoticeGuard(auth);
  if (isStaffHomeRoute) return _staffHomeGuard(auth);

  // --- Tutor ---
  if (isTutorRoute) return _tutorGuard(path, auth);

  // --- Student ---
  if (isStudentRoute) return _studentGuard(path, auth, student, isStudentStartRoute);

  // --- Public Space: open to read; posting needs a session ---
  if (path.startsWith('/public')) return _publicGuard(path, auth);

  return null; // unrecognized path: let GoRouter's own 404 handling apply
}
