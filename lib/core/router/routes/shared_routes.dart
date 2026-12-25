import 'package:go_router/go_router.dart';
import '../app_routes.dart';
import '../../../screens/shared/welcome_screen.dart';
import '../../../screens/shared/role_select_screen.dart';
import '../../../screens/setup/director_setup_screen.dart';
import '../../../screens/setup/setup_check_screen.dart';
import '../../../data/models/public_post.dart';
import '../../../screens/public/public_home_screen.dart';
import '../../../screens/public/public_post_detail_screen.dart';
import '../../../screens/public/public_compose_screen.dart';
import '../../../screens/public/public_review_screen.dart';
import '../../../screens/notices/notices_screen.dart';
import '../../../screens/suggestions/suggestion_inbox_screen.dart';
import '../../../screens/notices/notification_compose_screen.dart';
import '../../../screens/public/public_edit_screen.dart';
import '../../../screens/public/public_history_screen.dart';
import '../../../screens/public/public_log_screen.dart';
import '../../../screens/public/admission/apply_screen.dart';
import '../../../screens/public/admission/application_status_screen.dart';

List<RouteBase> sharedRoutes() => [
  // First-run setup routes.
  GoRoute(path: AppRoutes.setupCheck, builder: (_, __) => const SetupCheckScreen()),
  GoRoute(path: AppRoutes.setup, builder: (_, __) => const DirectorSetupScreen()),

  // Shared entry routes — wired to their real screens.
  GoRoute(path: AppRoutes.welcome, builder: (_, __) => const WelcomeScreen()),
  GoRoute(path: AppRoutes.roleSelect, builder: (_, __) => const RoleSelectScreen()),

  // Notices (staff and tutors)
  GoRoute(path: AppRoutes.notices, builder: (_, __) => const NoticesScreen()),
  // The suggestion box: the Registrar, Principal, Deputy and tutors. A message
  // id travels as `extra` to open one straight away.
  GoRoute(
    path: AppRoutes.suggestionBox,
    builder: (_, state) {
      final extra = state.extra;
      return extra is String
          ? SuggestionThreadScreen(id: extra)
          : const SuggestionInboxScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.notificationCompose,
    builder: (_, __) => const NotificationComposeScreen(),
  ),

  // Public space
  GoRoute(path: AppRoutes.publicApply, builder: (_, __) => const ApplyScreen()),
  GoRoute(
    path: AppRoutes.publicApplicationStatus,
    builder: (_, __) => const ApplicationStatusScreen(),
  ),
  GoRoute(path: AppRoutes.publicHome, builder: (_, __) => const PublicHomeScreen()),
  GoRoute(
    path: AppRoutes.publicPost,
    // If `extra` is lost, fall back to public home.
    builder: (_, state) {
      final post = state.extra;
      return post is PublicPost
          ? PublicPostDetailScreen(post: post)
          : const PublicHomeScreen();
    },
  ),
  GoRoute(path: AppRoutes.publicNew, builder: (_, __) => const PublicComposeScreen()),
  GoRoute(path: AppRoutes.publicReview, builder: (_, __) => const PublicReviewScreen()),
  GoRoute(path: AppRoutes.publicLog, builder: (_, __) => const PublicLogScreen()),
  GoRoute(
    path: AppRoutes.publicEdit,
    builder: (_, state) {
      final post = state.extra;
      return post is PublicPost
          ? PublicEditScreen(post: post)
          : const PublicHomeScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.publicHistory,
    builder: (_, state) {
      final post = state.extra;
      return post is PublicPost
          ? PublicHistoryScreen(post: post)
          : const PublicHomeScreen();
    },
  ),
    ];
