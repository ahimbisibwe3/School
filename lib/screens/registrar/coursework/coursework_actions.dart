// ignore_for_file: invalid_use_of_protected_member

part of 'coursework_screen.dart';

extension _CourseworkActions on _CourseworkScreenState {
  CourseworkEntry _entry(CourseworkRow row) {
    final saved = row.saved;
    if (saved != null) {
      return saved.copyWith(
        marks: row.marks,
        pendingChanges:
            saved.published && (saved.pendingChanges || row.isChanged),
      );
    }
    final subject = _subject!;
    return CourseworkEntry(
      admissionNumber: row.admissionNumber,
      subjectId: subject.id,
      subjectName: subject.name,
      programType: subject.programType.name,
      year: subject.year,
      semester: subject.semester,
      marks: row.marks,
    );
  }

  bool _allValid() {
    if (_rows!.every((r) => r.isValid)) return true;
    _say('Correct the marks shown in red first.');
    return false;
  }

  /// Runs a write, then records on each row what is now saved.
  Future<void> _write(
    Future<void> Function() write,
    Map<CourseworkRow, CourseworkEntry> saved,
    String done, {
    bool leave = false,
  }) async {
    setState(() => _busy = true);
    var ok = false;
    try {
      await write();
      if (!mounted) return;
      for (final item in saved.entries) {
        item.key.saved = item.value;
      }
      _say(done);
      ok = true;
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (ok && leave) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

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
    await _write(
      () => _repository.saveDrafts(changed.values.toList()),
      changed,
      'Saved. Students do not see unpublished changes.',
      leave: true,
    );
  }
}
