import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/app_routes.dart';
import '../../data/repositories/notice_repository.dart';
import '../../providers/auth_provider.dart';
import 'notice_destination.dart';

/// Opens what a tapped push alert is about, and marks it read. Falls back to
/// the notice list when the alert has no notice id, the notice is gone, or it
/// is only a message.
Future<void> openNoticeFromPush(
  BuildContext context,
  RemoteMessage? message,
) async {
  // A reminder only needs the app open: it is on the welcome screen.
  if (message?.data['reminder'] == '1') return;
  final router = GoRouter.of(context);
  final role = context.read<AuthProvider>().resolvedRole;
  final id = message?.data['noticeId'];
  if (id is String && id.isNotEmpty) {
    try {
      final repository = NoticeRepository();
      final notice = await repository.get(id);
      if (notice != null) {
        if (!notice.isRead) await repository.markRead(id);
        final destination = noticeDestination(notice, role);
        if (destination != null) {
          router.push(destination.path, extra: destination.extra);
          return;
        }
      }
    } on AppFailure {
      // Fall through to the list.
    }
  }
  router.push(AppRoutes.notices);
}
