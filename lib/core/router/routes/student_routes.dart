import 'package:go_router/go_router.dart';

import '../app_routes.dart';
import '../../../screens/student/results/student_results_screen.dart';
import '../../../screens/student/results/student_uhpab_screen.dart';
import '../../../screens/student/discipline/student_discipline_screen.dart';
import '../../../screens/student/placements/student_placements_screen.dart';
import '../../../screens/student/attendance/student_attendance_screen.dart';
import '../../../screens/student/fees/student_fees_screen.dart';
import '../../../screens/student/start/student_start_screen.dart';
import '../../../screens/student/dashboard/student_dashboard_screen.dart';
import '../../../screens/student/subject/student_subject_screen.dart';
import '../../../screens/student/settings/student_settings_screen.dart';
import '../../../screens/student/suggestions/suggestion_box_screen.dart';
import '../../../screens/student/account_inactive/student_account_inactive_screen.dart';

List<RouteBase> studentRoutes() => [
  // Student
  GoRoute(
    path: AppRoutes.studentStart,
    builder: (_, __) => const StudentStartScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentDashboard,
    builder: (_, __) => const StudentDashboardScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentSubject,
    builder: (_, __) => const StudentSubjectScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentFees,
    builder: (_, __) => const StudentFeesScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentResults,
    builder: (_, __) => const StudentResultsScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentUhpab,
    builder: (_, __) => const StudentUhpabScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentDiscipline,
    builder: (_, __) => const StudentDisciplineScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentPlacements,
    builder: (_, __) => const StudentPlacementsScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentAttendance,
    builder: (_, __) => const StudentAttendanceScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentSuggestions,
    builder: (_, __) => const SuggestionBoxScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentSettings,
    builder: (_, __) => const StudentSettingsScreen(),
  ),
  GoRoute(
    path: AppRoutes.studentAccountInactive,
    builder: (_, __) => const StudentAccountInactiveScreen(),
  ),
];
