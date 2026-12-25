import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/services/notification_service.dart';
import '../notices/notice_push_open.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import 'director_updates.dart';
import '../../widgets/device/device_access_flow.dart';
import '../../data/models/staff_account.dart';

part 'director_home_screen_register_notification_device.dart';

/// Director home: welcome, then the latest reports and notices. Everything
/// else is in the side drawer.
class DirectorHomeScreen extends StatefulWidget {
  const DirectorHomeScreen({super.key});

  @override
  State<DirectorHomeScreen> createState() => _DirectorHomeScreenState();
}

class _DirectorHomeScreenState extends State<DirectorHomeScreen> {
  final _notificationService = NotificationService();
  StreamSubscription<RemoteMessage>? _foregroundMessages;
  StreamSubscription<RemoteMessage>? _openedMessages;

  @override
  void initState() {
    super.initState();
    DeviceAccessFlow.runOnce(context);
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
    final account = context.watch<AuthProvider>().staffAccount;
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: Text(account?.positionLabel ?? 'Director'),
      ),
      drawer: directorDrawer(context, onHome: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
          children: [
            Center(
              child: Image.asset(
                'assets/icons/app_icon.png',
                height: 120,
                errorBuilder: (_, __, ___) => const AppIcon(AppIcons.hospital,
                  size: 96,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Welcome,',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMuted(context),
            ),
            Text(
              account?.name ?? '',
              textAlign: TextAlign.center,
              style: AppTypography.heading2(context),
            ),
            const SizedBox(height: 32),
            const DirectorUpdates(),
          ],
        ),
      ),
    );
  }
}
