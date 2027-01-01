import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_routes.dart';
import '../../data/models/notice.dart';
import '../../data/repositories/notice_repository.dart';

/// How many of [notices] are unread.
int _unread(List<Notice>? notices) =>
    (notices ?? const <Notice>[]).where((n) => !n.isRead).length;

/// Menu button with unread badge.
class DrawerMenuButton extends StatefulWidget {
  const DrawerMenuButton({super.key});

  @override
  State<DrawerMenuButton> createState() => _DrawerMenuButtonState();
}

class _DrawerMenuButtonState extends State<DrawerMenuButton> {
  late final _notices = NoticeRepository().watchMine();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Notice>>(
      stream: _notices,
      builder: (context, snapshot) {
        final unread = _unread(snapshot.data);
        return IconButton(
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            child: const Icon(Icons.menu),
          ),
          tooltip: 'Menu',
          onPressed: () => Scaffold.of(context).openDrawer(),
        );
      },
    );
  }
}

/// The Notices row at the top of the drawer, with the unread count.
class NoticesDrawerTile extends StatefulWidget {
  /// Runs the tap after closing the drawer (see StaffDrawer).
  final void Function(VoidCallback action) onAct;

  const NoticesDrawerTile({super.key, required this.onAct});

  @override
  State<NoticesDrawerTile> createState() => _NoticesDrawerTileState();
}

class _NoticesDrawerTileState extends State<NoticesDrawerTile> {
  late final _notices = NoticeRepository().watchMine();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Notice>>(
      stream: _notices,
      builder: (context, snapshot) {
        final unread = _unread(snapshot.data);
        return ListTile(
          leading: const AppIcon(AppIcons.bell),
          title: const Text('Notices'),
          trailing: unread > 0 ? Badge(label: Text('$unread')) : null,
          onTap: () => widget.onAct(() => context.push(AppRoutes.notices)),
        );
      },
    );
  }
}
