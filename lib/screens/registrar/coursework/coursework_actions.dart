// ignore_for_file: invalid_use_of_protected_member

part of 'coursework_screen.dart';

extension _CourseworkActions on _CourseworkScreenState {
  CourseworkEntry _entry(CourseworkRow row) {
    final saved = row.saved;
    if (saved != null) {
      return saved.copyWith(
        marks: row.marks,
        grade: _gradeOf(row.marks),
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
      grade: _gradeOf(row.marks),
    );
  }

  /// The grade the app works out; none until every part is marked.
  String? _gradeOf(CourseworkMarks marks) =>
      marks.isComplete ? _settings.gradeForPercent(marks.percent) : null;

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
    Future<void> Function()? after,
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
      if (after != null) {
        try {
          await after();
        } catch (_) {
          if (mounted) {
            _say('Saved, but the tutor\'s marks could not be marked as taken. '
                'Only the Registrar can do that.');
          }
        }
      }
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



  /// Asks why the Registrar changed a tutor's marks. Returns '' when none
  /// were changed, and null when the Registrar cancels.
  Future<String?> _reasonForCorrections(Iterable<CourseworkRow> rows) async {
    final corrected = [
      for (final row in rows)
        if (row.fromTutor &&
            !_sameValues(row.tutorValues ?? const {}, row.marks.values))
          row,
    ];
    if (corrected.isEmpty) return '';
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Why change ${corrected.length} tutor mark'
            '${corrected.length == 1 ? '' : 's'}?'),
        content: TextField(
          controller: controller,
          maxLength: 300,
          decoration: const InputDecoration(
              labelText: 'Reason (kept in the edit log)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () {
                if (controller.text.trim().length >= 3) {
                  Navigator.pop(ctx, controller.text.trim());
                }
              },
              child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    return reason;
  }

  static bool _sameValues(Map<String, double> a, Map<String, double> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);



}
