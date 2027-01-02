part of 'notices_screen.dart';

extension _NoticesScreenStateOpenBody on _NoticesScreenState {
  Widget _body(AsyncSnapshot<List<Notice>> snapshot, List<Notice> notices) {
    final archivedView = _showArchived;
    if (snapshot.hasError) {
      return AppErrorDisplay(failure: UnknownFailure(snapshot.error.toString()));
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const AppLoadingIndicator();
    }
    if (notices.isEmpty) {
      return AppEmptyState(
        icon: Icons.notifications_none,
        title: archivedView ? 'Nothing archived' : 'No notices',
        message: archivedView
            ? 'Notices you archive are kept here.'
            : 'Messages for you from the school will appear here.',
      );
    }
    return ListView.separated(
      itemCount: notices.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final n = notices[index];
        return ListTile(
          leading: Icon(
            n.sensitive
                ? Icons.lock_outline
                : n.isRead
                    ? Icons.notifications_none
                    : Icons.notifications_active,
          ),
          title: Text(
            n.title,
            style: TextStyle(
              fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
            ),
          ),
          subtitle: Text(
            n.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => _open(n),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('d MMM').format(n.createdAt),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (c) => _menu(n, c),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: n.isRead ? 'unread' : 'read',
                    child: Text(n.isRead ? 'Mark as unread' : 'Mark as read'),
                  ),
                  PopupMenuItem(
                    value: n.isArchived ? 'unarchive' : 'archive',
                    child: Text(n.isArchived ? 'Move to notices' : 'Archive'),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  if (n.kind == NoticeKind.directMessage.wire) ...[
                    const PopupMenuItem(value: 'report', child: Text('Report')),
                    if (n.fromUid.isNotEmpty)
                      const PopupMenuItem(
                          value: 'block', child: Text('Block sender')),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
