import 'package:go_router/go_router.dart';
import '../../../widgets/staff/registration_gate.dart';
import '../app_routes.dart';
import '../../../screens/principal/archive/archive_screen.dart';
import '../../../screens/principal/reports/release_report_screen.dart';
import '../../../screens/principal/fees/class_history_screen.dart';
import '../../../screens/staff/auth/staff_login_screen.dart';
import '../../../screens/staff/home/staff_home_screen.dart';
import '../../../screens/director/director_home_screen.dart';
import '../../../screens/director/director_people_screen.dart';
import '../../../screens/director/director_profile_screen.dart';
import '../../../screens/director/director_reports_screen.dart';
import '../../../screens/director/director_staff_screen.dart';
import '../../../screens/staff/assistants/my_assistants_screen.dart';
import '../../../screens/director/school_bio_screen.dart';
import '../../../screens/staff/settings/staff_settings_screen.dart';
import '../../../screens/staff/auth/staff_register_screen.dart';
import '../../../screens/staff/auth/staff_awaiting_screen.dart';
import '../../../screens/principal/staff/principal_staff_screen.dart';
import '../../../screens/bursar/detail/bursar_fee_detail_screen.dart';
import '../../../screens/bursar/dashboard/bursar_dashboard_screen.dart';
import '../../../screens/bursar/directory/bursar_students_screen.dart';
import '../../../screens/staff/notices/staff_notice_screen.dart';
import '../../../screens/staff/stock/drug_stock_screen.dart';
import '../../../screens/verification/approvals_screen.dart';
import '../../../screens/progress/teaching_progress_screen.dart';
import '../../../screens/discipline/my_reports_screen.dart';
import '../../../screens/shared/profile/profile_screen.dart';

List<RouteBase> staffRoutes() => [
  // Staff
  GoRoute(path: AppRoutes.staffLogin, builder: (_, __) => const StaffLoginScreen()),
  GoRoute(path: AppRoutes.staffRegister, builder: (_, __) => const RegistrationGate(child: StaffRegisterScreen())),
  GoRoute(path: AppRoutes.staffAwaiting, builder: (_, __) => const StaffAwaitingScreen()),
  GoRoute(path: AppRoutes.staffHome, builder: (_, __) => const StaffHomeScreen()),
  GoRoute(path: AppRoutes.staffProfile, builder: (_, __) => const ProfileScreen()),
  GoRoute(path: AppRoutes.staffSettings, builder: (_, __) => const StaffSettingsScreen()),
  GoRoute(path: AppRoutes.myReports, builder: (_, __) => const MyReportsScreen()),
  GoRoute(path: AppRoutes.approvals, builder: (_, __) => const ApprovalsScreen()),
  GoRoute(path: AppRoutes.teachingProgress, builder: (_, __) => const TeachingProgressScreen()),
  GoRoute(path: AppRoutes.myAssistants, builder: (_, __) => const MyAssistantsScreen()),
  GoRoute(path: AppRoutes.staffStudentNotice, builder: (_, __) => const StaffNoticeScreen()),
  GoRoute(path: AppRoutes.drugStock, builder: (_, __) => const DrugStockScreen()),

  // Director
  GoRoute(path: AppRoutes.directorHome, builder: (_, __) => const DirectorHomeScreen()),
  GoRoute(path: AppRoutes.directorProfile, builder: (_, __) => const DirectorProfileScreen()),
  GoRoute(path: AppRoutes.directorSchool, builder: (_, __) => const SchoolBioScreen()),
  GoRoute(path: AppRoutes.directorStaff, builder: (_, __) => const DirectorStaffScreen()),
  GoRoute(path: AppRoutes.directorReports, builder: (_, __) => const DirectorReportsScreen()),
  GoRoute(path: AppRoutes.directorDirectors, builder: (_, __) => const DirectorPeopleScreen(principal: false)),
  GoRoute(path: AppRoutes.directorPrincipalInfo, builder: (_, __) => const DirectorPeopleScreen(principal: true)),

  // Principal
  GoRoute(path: AppRoutes.principalDashboard, builder: (_, __) => const StaffHomeScreen()),
  GoRoute(path: AppRoutes.principalStaff, builder: (_, __) => const PrincipalStaffScreen()),
  GoRoute(path: AppRoutes.principalReports, builder: (_, __) => const ReleaseReportScreen()),
  GoRoute(path: AppRoutes.principalClassHistory, builder: (_, __) => const ClassHistoryScreen()),
  GoRoute(path: AppRoutes.principalArchive, builder: (_, __) => const ArchiveScreen()),
  GoRoute(path: AppRoutes.principalFees, builder: (_, __) => const BursarStudentsScreen(readOnly: true)),
  GoRoute(
    path: AppRoutes.principalFeeRecord,
    builder: (_, state) {
      final extra = state.extra;
      return extra is String
          ? BursarFeeDetailScreen(feeId: extra, readOnly: true)
          : const BursarDashboardScreen(readOnly: true);
    },
  ),
    ];
