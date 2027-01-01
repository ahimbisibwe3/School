import 'notice_destination.dart';
import 'student_notice_compose_screen.dart';
import 'package:material_ui/material_ui.dart';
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
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (choice) {
                  switch (choice) {
                    case 'students':
                      if (role == UserRole.director) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StudentNoticeComposeScreen(),
                          ),
                        );
                      } else {
                        context.push(AppRoutes.staffStudentNotice);
                      }
                    case 'new':
                      context.push(AppRoutes.notificationCompose);
                    case 'archived':
                      setState(() => _showArchived = !_showArchived);
                    case 'readAll':
                      _run(() => _repository.markAllRead(unread));
                  }
                },
                itemBuilder: (_) => [
                  if (auth.isUsableStaffSession &&
                      (role == UserRole.principal ||
                          role == UserRole.deputyPrincipal ||
                          role == UserRole.director))
                    const PopupMenuItem(
                      value: 'students',
                      child: Text('Notice to students'),
                    ),
                  if (canSend)
                    const PopupMenuItem(
                      value: 'new',
                      child: Text('New notification'),
                    ),
                  PopupMenuItem(
                    value: 'archived',
                    child:
                        Text(_showArchived ? 'Back to notices' : 'Archived'),
                  ),
                  if (unread.isNotEmpty && !_showArchived)
                    const PopupMenuItem(
                      value: 'readAll',
                      child: Text('Mark all read'),
                    ),
                ],
              ),
            ],
          ),
          body: _body(snapshot, notices),
        );
      },
    );
  }
}
