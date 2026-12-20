part of 'timetable_list_screen.dart';

extension _TimetableListTile on _TimetableListBodyState {
  Widget _tile(Timetable t) {
    final showStatus = widget.mode == TimetableListMode.registrar ||
        widget.mode == TimetableListMode.principal;
    final track = trackText(t);
    final subtitle = [
      t.type.label,
      if (t.academicYear.isNotEmpty) t.academicYear,
      if (track.isNotEmpty) track,
      if (t.updatedAt != null) 'Updated ${formatPostDate(t.updatedAt)}',
    ].join(' · ');

    final Widget trailing;
    if (_busyId == t.id) {
      trailing = const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (_canEdit) {
      trailing = PopupMenuButton<String>(
        onSelected: (value) {
          switch (value) {
            case 'edit':
              _open(t);
            case 'duplicate':
              _duplicate(t);
            case 'publish':
              _togglePublish(t);
            case 'delete':
              _delete(t);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Text('Open and edit')),
          PopupMenuItem(
            value: 'publish',
            child: Text(t.isPublished ? 'Unpublish' : 'Publish'),
          ),
          const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
          // Deleting goes through the Trash, so stays the Registrar's.
          if (StaffAccess.of(context).isRegistrar)
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      );
    } else {
      trailing = const Icon(Icons.chevron_right);
    }

    return ListTile(
      leading: Icon(t.type.icon, color: AppColors.primary),
      title: Text(t.title),
      subtitle: Text(subtitle),
      isThreeLine: subtitle.length > 48,
      onTap: () => _open(t),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showStatus)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                t.isPublished ? 'Published' : 'Draft',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: t.isPublished ? AppColors.success : AppColors.warning,
                ),
              ),
            ),
          trailing,
        ],
      ),
    );
  }
}
