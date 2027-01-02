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
      case 'report':
        return reportContent(
          context,
          kind: 'memo',
          targetId: n.id,
          excerpt: '${n.title}: ${n.body}',
          authorName: n.fromName,
        );
      case 'block':
        try {
          await _safety.block(n.fromUid, n.fromName);
        } on Exception {
          return _run(() async =>
              throw const UnknownFailure('Could not block. Try again.'));
        }
        return _run(() => _repository.markRead(n.id), '${n.fromName} blocked.');
    }
  }
}
