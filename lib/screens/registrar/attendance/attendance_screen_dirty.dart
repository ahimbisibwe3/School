// ignore_for_file: invalid_use_of_protected_member
part of 'attendance_screen.dart';

extension _AttendanceScreenStateDirty on _AttendanceScreenState {
  bool get _dirty => _rows?.any((r) => r.isChanged) ?? false;

  /// After the frame, once no text field is still using the controllers.
  void _disposeRows(List<AttendanceRow>? rows) {
    if (rows == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in rows) {
        row.field.dispose();
      }
    });
  }

  void _clearRows() {
    _load++;
    _disposeRows(_rows);
    _rows = null;
    _error = null;
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _save() async {
    final rows = _rows!;
    if (rows.any((r) => r.error != null)) {
      _say('Correct the values shown in red first.');
      return;
    }
    final subject = _subject!;
    final changed = {
      for (final row in rows)
        if (row.isChanged)
          row: row.percent == null
              ? null
              : Attendance(
                  subjectId: subject.id,
                  subjectName: subject.name,
                  year: subject.year,
                  semester: subject.semester,
                  percent: row.percent!,
                ),
    };
    if (changed.isEmpty) {
      _say('There is nothing new to save.');
      return;
    }
    setState(() => _busy = true);
    var saved = false;
    try {
      await _repository.save(subject.id, {
        for (final entry in changed.entries) entry.key.admissionNumber: entry.value,
      });
      if (!mounted) return;
      for (final entry in changed.entries) {
        entry.key.saved = entry.value;
      }
      _say('Saved.');
      saved = true;
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    // Leave once the screen is no longer busy, or the exit guard blocks it.
    if (saved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }
}
