import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';
import '../app_routes.dart';
import '../../../screens/tutor/dashboard/tutor_dashboard_screen.dart';
import '../../../screens/tutor/dashboard/tutor_account_inactive_screen.dart';
import '../../../screens/tutor/upload/tutor_upload_screen.dart';
import '../../../screens/tutor/archive/tutor_archive_screen.dart';
import '../../../screens/tutor/subject/tutor_subject_screen.dart';
import '../../../screens/tutor/settings/tutor_settings_screen.dart';
import '../../../screens/shared/profile/profile_screen.dart';

List<RouteBase> tutorRoutes() => [
  // Tutor
  GoRoute(path: AppRoutes.tutorDashboard, builder: (_, __) => const TutorDashboardScreen()),
  // Unused stub; see TutorDashboardScreen.
  GoRoute(path: AppRoutes.tutorNotAssigned, builder: (_, __) => const _Stub('TutorNotAssigned')),
  GoRoute(path: AppRoutes.tutorUpload, builder: (_, __) => const TutorUploadScreen()),
  GoRoute(path: AppRoutes.tutorArchive, builder: (_, __) => const TutorArchiveScreen()),
  GoRoute(path: AppRoutes.tutorSubject, builder: (_, __) => const TutorSubjectScreen()),
  GoRoute(path: AppRoutes.tutorProfile, builder: (_, __) => const ProfileScreen()),
  GoRoute(path: AppRoutes.tutorSettings, builder: (_, __) => const TutorSettingsScreen()),
  GoRoute(path: AppRoutes.tutorAccountInactive, builder: (_, __) => const TutorAccountInactiveScreen()),
    ];

/// Temporary placeholder screen.
class _Stub extends StatelessWidget {
  final String label;
  const _Stub(this.label);

  @override
  Widget build(BuildContext context) {
    return Center(child: Text('$label (stub — screen not yet built)'));
  }
}
