part of 'coursework_screen.dart';

extension _CourseworkActionsPublish on _CourseworkScreenState {
  Future<void> _publish() async {
    if (!_allValid()) return;
    final ready = <CourseworkRow, CourseworkEntry>{};
    final unfinished = <CourseworkRow, CourseworkEntry>{};
    for (final row in _rows!) {
      final saved = row.saved;
      final isNew = saved == null || !saved.published || saved.pendingChanges;
      if (row.marks.isComplete) {
        if (isNew || row.isChanged) {
          ready[row] = _entry(row).copyWith(
            published: true,
            pendingChanges: false,
          );
        }
      } else if (row.isChanged) {
        unfinished[row] = _entry(row);
      }
    }
    if (ready.isEmpty) {
      _say(
        'Nothing to publish. A student needs every part marked, and published '
        'marks must have changed.',
      );
      return;
    }
    final retakes = ready.values.where((e) => e.marks.isRetake).length;
    final confirmed = await _confirm(
      'Publish ${ready.length} result(s)?',
      'Each student will see their own marks.'
          '${retakes > 0 ? ' $retakes marked Retake.' : ''}'
          '${unfinished.isNotEmpty ? ' ${unfinished.length} unfinished will be saved as drafts only.' : ''}',
      'Publish',
    );
    if (!confirmed || !mounted) return;
    final reason = await _reasonForCorrections([...ready.keys, ...unfinished.keys]);
    if (reason == null || !mounted) return;
    await _write(
      () async {
        if (unfinished.isNotEmpty) {
          try {
            await _repository.saveDrafts(unfinished.values.toList());
          } on SentForApproval {
            // Queued; the publish below is queued too and says so.
          }
        }
        await _repository.publish(ready.values.toList());
      },
      {...unfinished, ...ready},
      'Published ${ready.length} result(s).',
      leave: true,
      after: () => _takeTutorMarks([...ready.keys, ...unfinished.keys], reason),
    );
  }

  Future<void> _recall(List<CourseworkRow> rows) async {
    final recalled = {
      for (final row in rows)
        if (row.saved case final saved? when saved.published)
          row: saved.copyWith(published: false, pendingChanges: false),
    };
    if (recalled.isEmpty) {
      _say('Nothing is published.');
      return;
    }
    final confirmed = await _confirm(
      'Recall ${recalled.length} result(s)?',
      'Students will no longer see them. The saved marks are kept.',
      'Recall',
    );
    if (!confirmed || !mounted) return;
    await _write(
      () => _repository.recall(recalled.values.toList()),
      recalled,
      'Recalled ${recalled.length} result(s).',
    );
  }
}
