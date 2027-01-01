import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/director_report.dart';
import '../../data/models/notice.dart';
import '../../data/repositories/director_report_repository.dart';
import '../../data/repositories/notice_repository.dart';
import 'director_report_screen.dart';

part 'director_updates_recent_report_groups.dart';

/// Director home: the latest released reports and the newest notices.
class DirectorUpdates extends StatefulWidget {
  const DirectorUpdates({super.key});

  @override
  State<DirectorUpdates> createState() => _DirectorUpdatesState();
}

class _DirectorUpdatesState extends State<DirectorUpdates> {
  late final _reports = DirectorReportRepository().watchAll();
  late final _notices = NoticeRepository().watchMine();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Updates', style: AppTypography.heading3(context)),
        const SizedBox(height: 8),
        StreamBuilder<List<DirectorReport>>(
          stream: _reports,
          builder: (context, reports) => StreamBuilder<List<Notice>>(
            stream: _notices,
            builder: (context, notices) {
              if (!reports.hasData && !notices.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final groups = recentReportGroups(reports.data ?? const []);
              final recent = (notices.data ?? const <Notice>[]).take(3);
              if (groups.isEmpty && recent.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Nothing new. You are all caught up.',
                    style: AppTypography.bodyMuted(context),
                  ),
                );
              }
              return Column(
                children: [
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
                  for (final n in recent)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          n.isRead
                              ? Icons.notifications_none
                              : Icons.notifications_active,
                        ),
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
      ],
    );
  }
}
