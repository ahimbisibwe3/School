// ignore_for_file: invalid_use_of_protected_member
part of 'trash_screen.dart';

extension _TrashScreenStateShown on _TrashScreenState {
  List<TrashItem> _shown(List<TrashItem> all) => [
        for (final i in all)
          if ((_kind == null || i.kind == _kind) && i.matches(_query)) i,
      ];

  List<TrashItem> _chosen(List<TrashItem> all) =>
      [for (final i in all) if (_selected.contains(i.id)) i];

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _run(Future<String> Function() work) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      messenger.showSnackBar(SnackBar(content: Text(await work())));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _selected.clear();
        });
      }
    }
  }

  Future<void> _restore(List<TrashItem> items) => _run(() async {
        final r = await _repository.restoreAll(items);
        if (r.failed.isEmpty) return 'Restored ${r.restored}.';
        return 'Restored ${r.restored}. Could not restore: '
            '${r.failed.join(', ')}.';
      });

  Future<void> _empty(List<TrashItem> items, {required bool everything}) async {
    final ok = await _confirm(
      everything ? 'Empty Trash?' : 'Delete ${items.length} for good?',
      'This cannot be undone. Students are not in Trash and are not affected.',
      'Delete',
    );
    if (!ok) return;
    await _run(() async {
      await _repository.empty(items);
      return 'Deleted ${items.length}.';
    });
  }
}
