part of 'notices_screen.dart';

extension _NoticesScreenStateOpen on _NoticesScreenState {
  Future<void> _open(Notice notice) async {
    if (!notice.isRead) {
      try {
        await _repository.markRead(notice.id);
      } on AppFailure {
        // Reading still works; it will show as unread until it saves.
      }
    }
    if (!mounted) return;
    final screen = context;
    await showDialog<void>(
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
          // A stock alert goes straight to the stock.
          if (notice.ref?.type == 'drug_stock')
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                screen.push(AppRoutes.drugStock);
              },
              child: const Text('Open drug stock'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _when(DateTime time) => DateFormat('d MMM yyyy, HH:mm').format(time);

  Widget _body(AsyncSnapshot<List<Notice>> snapshot, List<Notice> notices) {
    if (snapshot.hasError) {
      return AppErrorDisplay(failure: UnknownFailure(snapshot.error.toString()));
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const AppLoadingIndicator();
    }
    if (notices.isEmpty) {
      return const AppEmptyState(
        icon: Icons.notifications_none,
        title: 'No notices',
        message: 'Messages for you from the school will appear here.',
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
          trailing: Text(
            DateFormat('d MMM').format(n.createdAt),
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          onTap: () => _open(n),
        );
      },
    );
  }
}
