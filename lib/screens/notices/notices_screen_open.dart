part of 'notices_screen.dart';

extension _NoticesScreenStateOpen on _NoticesScreenState {
  /// Tap: goes straight to what the notice is about and marks it read. A
  /// notice that is only a message opens as a popup instead. Tapping again
  /// opens it again; it is never marked unread by opening.
  Future<void> _open(Notice notice) async {
    if (!notice.isRead) await _run(() => _repository.markRead(notice.id));
    if (!mounted) return;
    final role = context.read<AuthProvider>().resolvedRole;
    final destination = noticeDestination(notice, role);
    if (destination != null) {
      context.push(destination.path, extra: destination.extra);
      return;
    }
    await _showMessage(notice);
  }

  Future<void> _run(Future<void> Function() action, [String? done]) async {
    try {
      await action();
      if (done != null && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(done)));
      }
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(Notice notice) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this notice?'),
        content: const Text('It is removed from your list and cannot be brought back.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() => _repository.delete(notice.id), 'Notice deleted.');
  }

  Future<void> _menu(Notice n, String choice) async {
    switch (choice) {
      case 'read':
        return _run(() => _repository.markRead(n.id));
      case 'unread':
        return _run(() => _repository.markUnread(n.id));
      case 'archive':
        return _run(() => _repository.archive(n.id), 'Archived.');
      case 'unarchive':
        return _run(() => _repository.unarchive(n.id), 'Moved back to notices.');
      case 'delete':
        return _delete(n);
    }
  }

  Future<void> _showMessage(Notice notice) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(notice.title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${notice.kindLabel} · ${_when(notice.createdAt)}'
                  '${notice.fromName.isEmpty ? '' : ' · ${notice.fromName}'}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Text(notice.body),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );

  String _when(DateTime time) => DateFormat('d MMM yyyy, HH:mm').format(time);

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
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
