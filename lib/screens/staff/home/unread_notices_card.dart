import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/notice.dart';
import '../../../data/repositories/notice_repository.dart';
import '../../../data/repositories/safety_repository.dart';
import '../../../widgets/common/app_icon.dart';

/// Unread, not archived, and not a memo from a blocked sender.
bool isWaitingNotice(Notice n, Map<String, String> blocked) =>
    !n.isRead &&
    !n.isArchived &&
    !(n.kind == NoticeKind.directMessage.wire && blocked.containsKey(n.fromUid));

/// A reminder of unread notices. Gone once they are read; the notices
/// themselves stay on the Notices page.
class UnreadNoticesCard extends StatefulWidget {
  const UnreadNoticesCard({super.key});

  @override
  State<UnreadNoticesCard> createState() => _UnreadNoticesCardState();
}

class _UnreadNoticesCardState extends State<UnreadNoticesCard> {
  late final _notices = NoticeRepository().watchMine();
  late final _blocked = SafetyRepository().watchBlocked();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, String>>(
      stream: _blocked,
      builder: (context, blocked) => StreamBuilder<List<Notice>>(
        stream: _notices,
        builder: (context, snapshot) {
          final unread = (snapshot.data ?? const <Notice>[])
              .where((n) => isWaitingNotice(n, blocked.data ?? const {}))
              .length;
          if (unread == 0) return const SizedBox.shrink();
          return Card(
            child: ListTile(
              leading: const AppIcon(AppIcons.bell, color: AppColors.primary),
              title: Text(
                unread == 1 ? '1 unread notice' : '$unread unread notices',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.notices),
            ),
          );
        },
      ),
    );
  }
}
