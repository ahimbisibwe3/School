import 'package:go_router/go_router.dart';
import '../app_routes.dart';
import '../../../screens/staff/home/staff_home_screen.dart';
import '../../../screens/bursar/results/result_access_screen.dart';
import '../../../screens/bursar/admissions/application_payments_screen.dart';
import '../../../screens/bursar/add/bursar_add_fee_screen.dart';
import '../../../screens/bursar/bulk/bursar_bulk_tuition_screen.dart';
import '../../../data/models/student_entry.dart';
import '../../../data/models/student_fee.dart';
import '../../../screens/bursar/circular/circular_balances_screen.dart';
import '../../../screens/bursar/circular/circular_class_screen.dart';
import '../../../screens/bursar/circular/circular_editor_screen.dart';
import '../../../screens/bursar/circular/circular_issue_screen.dart';
import '../../../screens/bursar/circular/circular_reminders_screen.dart';
import '../../../screens/bursar/circular/circular_receipts_screen.dart';
import '../../../screens/bursar/circular/circular_list_screen.dart';
import '../../../screens/bursar/detail/bursar_fee_detail_screen.dart';
import '../../../screens/bursar/dashboard/bursar_dashboard_screen.dart';
import '../../../screens/bursar/directory/bursar_students_screen.dart';

List<RouteBase> bursarRoutes() => [
  // Bursar
  GoRoute(path: AppRoutes.bursarAdmissions, builder: (_, __) => const ApplicationPaymentsScreen()),
  GoRoute(path: AppRoutes.bursarResultAccess, builder: (_, __) => const ResultAccessScreen()),
  GoRoute(path: AppRoutes.bursarBulk, builder: (_, __) => const BursarBulkTuitionScreen()),
  GoRoute(path: AppRoutes.bursarCirculars, builder: (_, __) => const CircularListScreen()),
  GoRoute(
    path: AppRoutes.bursarCircularEdit,
    // The semester travels as `extra`; without it, show the list.
    builder: (_, state) => state.extra is String
        ? CircularEditorScreen(semester: state.extra! as String)
        : const CircularListScreen(),
  ),
  GoRoute(
    path: AppRoutes.bursarCircularClass,
    builder: (_, state) => state.extra is CircularClassArgs
        ? CircularClassScreen(args: state.extra! as CircularClassArgs)
        : const CircularListScreen(),
  ),
  GoRoute(
    path: AppRoutes.bursarCircularBalances,
    builder: (_, state) => state.extra is String
        ? CircularBalancesScreen(semester: state.extra! as String)
        : const CircularListScreen(),
  ),
  GoRoute(
    path: AppRoutes.bursarCircularIssue,
    builder: (_, state) => state.extra is String
        ? CircularIssueScreen(semester: state.extra! as String)
        : const CircularListScreen(),
  ),
  GoRoute(
    path: AppRoutes.bursarCircularReceipts,
    builder: (_, state) => state.extra is String
        ? CircularReceiptsScreen(semester: state.extra! as String)
        : const CircularListScreen(),
  ),
  GoRoute(
    path: AppRoutes.bursarCircularReminders,
    builder: (_, state) => state.extra is String
        ? CircularRemindersScreen(semester: state.extra! as String)
        : const CircularListScreen(),
  ),
  GoRoute(path: AppRoutes.bursarDashboard, builder: (_, __) => const StaffHomeScreen()),
  GoRoute(path: AppRoutes.bursarFees, builder: (_, __) => const BursarStudentsScreen()),
  GoRoute(
    path: AppRoutes.bursarAdd,
    builder: (_, state) {
      final extra = state.extra;
      return BursarAddFeeScreen(
        from: extra is StudentFee ? extra : null,
        entry: extra is StudentEntry ? extra : null,
      );
    },
  ),
  GoRoute(
    path: AppRoutes.bursarRecord,
    // The record id travels as `extra`; without it, show the list.
    builder: (_, state) {
      final extra = state.extra;
      return extra is String
          ? BursarFeeDetailScreen(feeId: extra)
          : const BursarDashboardScreen();
    },
  ),
    ];
