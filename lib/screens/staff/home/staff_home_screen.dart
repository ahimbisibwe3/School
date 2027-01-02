import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/position_welcome.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/timetable.dart';
import '../../../data/repositories/public_post_repository.dart';
import '../../../data/repositories/timetable_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../data/services/notification_service.dart';
import '../../notices/notice_push_open.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../public/public_post_widgets.dart';
import '../../verification/approvals_home_card.dart';
import '../../../widgets/common/reminders_card.dart';
import 'staff_results_feed.dart';
import 'unread_notices_card.dart';
import '../../../widgets/device/device_access_flow.dart';
import '../../../data/models/staff_account.dart';

part 'staff_home_actions.dart';
part 'staff_home_screen_register_notification_device.dart';
part 'staff_home_screen_welcome_children.dart';
part 'staff_home_screen_unfinished_children.dart';

/// Staff home: logo, welcome, and reminders of waiting work. The options
/// themselves are in the side drawer.
class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _Unfinished {
  final List<Timetable> drafts;
  final int pendingPosts;

  const _Unfinished(this.drafts, this.pendingPosts);

  bool get isEmpty => drafts.isEmpty && pendingPosts == 0;
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  final _notificationService = NotificationService();
  StreamSubscription<RemoteMessage>? _foregroundMessages;
  StreamSubscription<RemoteMessage>? _openedMessages;
  late Future<_Unfinished> _future;

  @override
  void initState() {
    super.initState();
    DeviceAccessFlow.runOnce(context);
    _future = _load();
    unawaited(_registerNotificationDevice());
    _foregroundMessages =
        _notificationService.onForegroundMessage.listen(_showPushAlert);
    _openedMessages = _notificationService.onMessageOpenedApp.listen(
      _openNotices,
    );
    unawaited(_openInitialNotification());
  }

  @override
  void dispose() {
    unawaited(_foregroundMessages?.cancel());
    unawaited(_openedMessages?.cancel());
    unawaited(_notificationService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final staff = auth.staffAccount;
    final access = StaffAccess(auth.resolvedRole, roles: staff?.roles ?? const []);

    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: Text(staff?.positionLabel ?? 'Home'),
      ),
      drawer: homeDrawer(context),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
          children: [
            ..._welcomeChildren(context, staff),
            const RemindersCard(),
            const UnreadNoticesCard(),
            ApprovalsHomeCard(
              access: access,
              onTap: () => _open(AppRoutes.approvals),
            ),
            const StaffResultsFeed(),
            if (access.hasNoRoles || access.isNurse)
              ..._customStaffWelcome(context, staff?.positionLabel)
            else
              ..._unfinishedChildren(context, access),
          ],
        ),
      ),
    );
  }
}
