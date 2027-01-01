part of 'coursework_screen.dart';

extension _CourseworkActionsReview on _CourseworkScreenState {
  Future<void> _saveDrafts() async {
    if (!_allValid()) return;
    final changed = {
      for (final row in _rows!)
        if (row.isChanged) row: _entry(row),
    };
    if (changed.isEmpty) {
      _say('There is nothing new to save.');
      return;
    }
    final reason = await _reasonForCorrections(changed.keys);
    if (reason == null || !mounted) return;
    await _write(
      () => _repository.saveDrafts(changed.values.toList()),
      changed,
      'Saved. Students do not see unpublished changes.',
      leave: true,
      after: () => _takeTutorMarks(changed.keys, reason),
    );
  }

  /// Marks each row's tutor submission as taken, logging any correction.
  Future<void> _takeTutorMarks(Iterable<CourseworkRow> rows, String reason) async {
    for (final row in rows) {
      final tutor = row.tutor;
      if (tutor == null) continue;
      await _sheets.take(tutor, row.marks.values, reason);
    }
  }
}
