import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/seen_reports.dart';
import '../../data/models/director_report.dart';
import '../../data/models/notice.dart';
import '../../data/repositories/director_report_repository.dart';
import '../../data/repositories/notice_repository.dart';
import '../../data/repositories/safety_repository.dart';
import '../staff/home/unread_notices_card.dart';
import 'director_report_screen.dart';

part 'director_updates_recent_report_groups.dart';

/// Director home: reports not yet opened and unread notices. Nothing at all
/// when there are none; they stay on the Reports and Notices pages.
class DirectorUpdates extends StatefulWidget {
  const DirectorUpdates({super.key});

  @override
  State<DirectorUpdates> createState() => _DirectorUpdatesState();
}

class _DirectorUpdatesState extends State<DirectorUpdates> {
  late final _reports = DirectorReportRepository().watchAll();
  late final _notices = NoticeRepository().watchMine();
  Map<String, String> _blocked = const {};
  StreamSubscription<Map<String, String>>? _blockedSub;

  @override
  void initState() {
    super.initState();
    SeenReports.load();
    _blockedSub = SafetyRepository().watchBlocked().listen(
      (blocked) => setState(() => _blocked = blocked),
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _blockedSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>?>(
      valueListenable: SeenReports.ids,
      builder: (context, seen, _) => StreamBuilder<List<DirectorReport>>(
        stream: _reports,
        builder: (context, reports) => StreamBuilder<List<Notice>>(
          stream: _notices,
          builder: (context, notices) {
            final all = reports.data ?? const <DirectorReport>[];
            final groups = seen == null
                ? const <List<DirectorReport>>[]
                : recentReportGroups(all, limit: all.length)
                    .where((g) => !seen.contains(g.first.id))
                    .take(3)
                    .toList();
            final unread = (notices.data ?? const <Notice>[])
                .where((n) => isWaitingNotice(n, _blocked))
                .take(3)
                .toList();
            if (groups.isEmpty && unread.isEmpty) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Updates', style: AppTypography.heading3(context)),
                const SizedBox(height: 8),
                for (final g in groups)
                  Card(
                    child: ListTile(
                      leading: const AppIcon(AppIcons.pageFacingUp),
                      title: Text(g.first.title),
                      subtitle: Text(
                        '${g.first.period} \u00b7 version ${g.first.version}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DirectorReportScreen(versions: g),
                        ),
                      ),
                    ),
                  ),
                for (final n in unread)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications_active),
                      title: Text(n.title),
                      subtitle: Text(
                        n.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(AppRoutes.notices),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
