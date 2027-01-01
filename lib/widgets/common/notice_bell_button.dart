import 'package:material_ui/material_ui.dart';
import 'app_icon.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_routes.dart';
import '../../data/models/notice.dart';
import '../../data/repositories/notice_repository.dart';

/// Unread bell for screens without a drawer.
class NoticeBellButton extends StatefulWidget {
  const NoticeBellButton({super.key});

  @override
  State<NoticeBellButton> createState() => _NoticeBellButtonState();
}

class _NoticeBellButtonState extends State<NoticeBellButton> {
  late final _notices = NoticeRepository().watchMine();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Notice>>(
      stream: _notices,
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? const <Notice>[])
            .where((n) => !n.isRead)
            .length;
        return IconButton(
          tooltip: 'Notices',
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            child: const AppIcon(AppIcons.bell),
          ),
          onPressed: () => context.push(AppRoutes.notices),
        );
      },
    );
  }
}
