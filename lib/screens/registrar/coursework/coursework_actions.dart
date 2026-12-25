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

  /// Sends a tutor's marks back with a note.
  Future<void> _sendBack(CourseworkRow row) async {
    final tutor = row.tutor;
    if (tutor == null) return;
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Send ${row.name} back to the tutor?'),
        content: TextField(
          controller: controller,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'What to check'),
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
              child: const Text('Send back')),
        ],
      ),
    );
    controller.dispose();
    if (note == null || !mounted) return;
    try {
      await _sheets.sendBack(tutor, note);
      await _tellTutor(row, tutor, note);
      if (mounted) {
        _say('Sent back. The tutor can change the marks and send them again.');
        _loadClass(_subject!);
      }
    } catch (_) {
      if (mounted) _say('Could not send back. Check your connection.');
    }
  }

  /// The corrections made to a student's tutor marks, with the reason.
  Future<void> _showEdits(CourseworkRow row) async {
    final tutor = _tutorAll[row.admissionNumber];
    if (tutor == null) return;
    List<MarkEdit> edits;
    try {
      edits = await _sheets.editsFor(tutor);
    } catch (_) {
      if (mounted) _say('Could not load the corrections.');
      return;
    }
    if (!mounted) return;
    String show(Map<String, double> m) => row.parts
        .where((p) => m.containsKey(p.key))
        .map((p) => '${p.label} ${CourseworkMarks.format(m[p.key]!)}')
        .join(', ');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Corrections: ${row.name}'),
        content: SingleChildScrollView(
          child: edits.isEmpty
              ? const Text('The tutor\'s marks were not changed.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in edits)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text('${e.at == null ? '' : '${e.at!.toLocal().toString().substring(0, 16)}\n'}'
                            'Was: ${show(e.before)}\nNow: ${show(e.after)}\n'
                            'Reason: ${e.reason}'),
                      ),
                  ],
                ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  /// Tells the tutor, best effort: failing to send never undoes the send-back.
  Future<void> _tellTutor(CourseworkRow row, TutorMark tutor, String note) async {
    if (tutor.tutorId.isEmpty) return;
    try {
      final account = context.read<AuthProvider>().staffAccount;
      await NoticeRepository().send(
        toUid: tutor.tutorId,
        kind: NoticeKind.marksReturned,
        title: 'Marks sent back: ${row.name}',
        body: note,
        fromName: account?.name ?? '',
        ref: (type: 'tutor_marks', id: '${tutor.subjectId}_${tutor.admissionNumber}'),
      );
    } catch (_) {
      // The tutor still sees the note on the student's marks.
    }
  }
}
