part of 'registrar_routes.dart';

List<RouteBase> registrarRoutes() => [
  ..._registrarMainRoutes(),
  ..._registrarMoreRoutes(),
];

List<RouteBase> _registrarMainRoutes() => [
  GoRoute(path: AppRoutes.registrarAdmissions, builder: (_, __) => const AdmissionsScreen()),
  // Registrar (work screens are still the original Admin screens)
  GoRoute(path: AppRoutes.registrarDashboard, builder: (_, __) => const StaffHomeScreen()),
  GoRoute(path: AppRoutes.registrarStructure, builder: (_, __) => const ClassesScreen()),
  GoRoute(path: AppRoutes.registrarDepartedTutors, builder: (_, __) => const DepartedTutorsScreen()),
  GoRoute(path: AppRoutes.registrarTutors, builder: (_, __) => const AdminTutorsScreen()),
  GoRoute(path: AppRoutes.registrarStudents, builder: (_, __) => const AdminStudentsScreen()),
  GoRoute(path: AppRoutes.registrarCoursework, builder: (_, __) => const CourseworkClassesScreen()),
  GoRoute(path: AppRoutes.registrarAttendance, builder: (_, __) => const AttendanceClassesScreen()),

  GoRoute(
    path: AppRoutes.registrarStudentDetail,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? StudentDetailScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.registrarUhpab,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? UhpabScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.registrarUhpabSittings,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? UhpabSittingsScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.disciplineInbox,
    builder: (_, __) => const DisciplineInboxScreen(),
  ),
  GoRoute(path: AppRoutes.registrarTrash, builder: (_, __) => const TrashScreen()),
  GoRoute(
    path: AppRoutes.registrarSemesterCalendar,
    builder: (_, __) => const SemesterCalendarScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarCircularDates,
    builder: (_, __) => const CircularDatesScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarIntakes,
    builder: (_, __) => const IntakesScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarResults,
    builder: (_, __) => const ResultsScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarPublishResults,
    builder: (_, __) => const UhpabPublishScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarReentry,
    builder: (_, __) => const ReentryListScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarReentryStudent,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? ReentrySheetScreen(student: extra)
          : const ReentryListScreen();
    },
  ),
];
