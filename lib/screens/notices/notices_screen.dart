import 'notice_destination.dart';
import 'student_notice_compose_screen.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/errors/app_failure.dart';
import '../../core/constants/user_role.dart';
import '../../core/router/app_routes.dart';
import '../../data/models/notice.dart';
import '../../data/repositories/notice_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';

part 'notices_screen_open.dart';
part 'notices_screen_open_show_message.dart';
part 'notices_screen_open_body.dart';

/// The signed-in person's notices, newest first. Opening one marks it read.
class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  final _repository = NoticeRepository();
  late final _notices = _repository.watchMine();
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final role = auth.resolvedRole;
    final canSend = auth.isUsableTutorSession ||
        (auth.isUsableStaffSession &&
            [
              UserRole.principal,
              UserRole.deputyPrincipal,
              UserRole.registrar,
              UserRole.bursar,
              // A position (nurse, sports master...) writes to the office;
              // the Worker limits who they can pick.
              UserRole.staffMember,
            ].contains(role));
    return StreamBuilder<List<Notice>>(
      stream: _notices,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <Notice>[];
        final notices =
            all.where((n) => n.isArchived == _showArchived).toList();
        final unread = notices.where((n) => !n.isRead).toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(_showArchived ? 'Archived' : 'Notices'),
            actions: [
              if (auth.isUsableStaffSession &&
                  (role == UserRole.principal ||
                      role == UserRole.deputyPrincipal))
                IconButton(
                  tooltip: 'Notice to students',
                  icon: const AppIcon(AppIcons.advertising),
                  onPressed: () => context.push(AppRoutes.staffStudentNotice),
                ),
              if (auth.isUsableStaffSession && role == UserRole.director)
                IconButton(
                  tooltip: 'Notice to students',
                  icon: const AppIcon(AppIcons.advertising),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StudentNoticeComposeScreen(),
                    ),
                  ),
                ),
              if (canSend)
                IconButton(
                  tooltip: 'New notification',
                  icon: const Icon(Icons.edit_notifications_outlined),
                  onPressed: () => context.push(AppRoutes.notificationCompose),
                ),
              IconButton(
                tooltip: _showArchived ? 'Back to notices' : 'Archived',
                icon: Icon(
                  _showArchived ? Icons.inbox_outlined : Icons.archive_outlined,
                ),
                onPressed: () => setState(() => _showArchived = !_showArchived),
              ),
              if (unread.isNotEmpty && !_showArchived)
                TextButton(
                  onPressed: () => _repository.markAllRead(unread),
                  child: const Text('Mark all read'),
                ),
            ],
          ),
          body: _body(snapshot, notices),
        );
      },
    );
  }
}
