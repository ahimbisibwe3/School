// ignore_for_file: invalid_use_of_protected_member
part of 'timetable_list_screen.dart';

extension _TimetableListActionsTogglePublish on _TimetableListBodyState {
  Future<void> _togglePublish(Timetable t) async {
    setState(() => _busyId = t.id);
    try {
      await _repository.setStatus(
        t.id,
        t.isPublished ? TimetableStatus.draft : TimetableStatus.published,
      );
      _snack(t.isPublished ? 'Unpublished.' : 'Published.');
      await _refresh();
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(Timetable t) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${t.title}"?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busyId = t.id);
    try {
      await _repository.delete(t.id);
      _snack('Deleted.');
      await _refresh();
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}
