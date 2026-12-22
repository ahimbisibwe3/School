// ignore_for_file: invalid_use_of_protected_member

part of 'release_report_screen.dart';

extension _ReleaseReportScreenStateLoadFigures on _ReleaseReportScreenState {
  /// The first load: the period starts from the school's semester calendar
  /// (this semester's dates, with this and the next as choices). Nothing
  /// is filled in when the calendar is not set.
  Future<Map<String, int>> _start() async {
    try {
      final cal = await SemesterCalendarRepository().watch().first;
      final windows = <_Window>[];
      final start = cal.dateOf(CalendarDate.startsOn);
      if (start != null) {
        windows.add((
          label: ReportRange.labelFor(start),
          from: start,
          to: cal.dateOf(CalendarDate.endsOn),
        ));
      }
      final next = cal.dateOf(CalendarDate.nextStartsOn);
      if (next != null) {
        windows.add((
          label: ReportRange.labelFor(next),
          from: next,
          to: cal.dateOf(CalendarDate.nextEndsOn),
        ));
      }
      _windows = windows;
      if (windows.isNotEmpty) {
        _period.text = windows.first.label;
        _from = windows.first.from;
        _to = windows.first.to;
      }
    } catch (_) {
      // No calendar to read: the period is typed in.
    }
    return _recount();
  }

  /// Counts the figures for the typed report and dates, and starts the
  /// editable lines from them.
  Future<Map<String, int>> _recount() async {
    final key = DirectorReportType.keyFor(_typeName.text);
    final known = DirectorReportType.known(key ?? '');
    final counted = await _count(known);
    // Text values are not counted, so they stay when the figures are counted
    // again.
    final kept = [for (final l in _lines) if (l.isText) l];
    for (final l in _lines) {
      if (!l.isText) l.dispose();
    }
    _countedFor = known?.name;
    _counted = counted;
    _lines = [
      for (final e in counted.entries) _FigureLine(e.key, e.value),
      ...kept,
    ];
    return counted;
  }

  Future<Map<String, int>> _count(DirectorReportType? type) async {
    if (type == null) return const {};
    if (type == DirectorReportType.financial) {
      return FinancialFigures.figures(await _fees);
    }
    if (type == DirectorReportType.staff) {
      return StaffFigures.figures(
        staff: await _staff,
        tutors: await _tutors,
      );
    }
    final students = await _students;
    if (type == DirectorReportType.academic) {
      return AcademicReport.figures(students);
    }
    final range = ReportRange(from: _from, to: _to);
    if (type == DirectorReportType.lifecycle) {
      return LifecycleFigures.figures(
        students: students,
        changes: await _changes,
        range: range,
      );
    }
    return DisciplineFigures.figures(
      cases: await _cases,
      pendingReports: await _pending,
      students: students,
      range: range,
    );
  }

  /// The lines as typed, or a message saying what is wrong with them.
  (Map<String, dynamic>?, String?) _typedFigures() {
    final out = <String, dynamic>{};
    for (final l in _lines) {
      final name = l.name.text.trim();
      if (name.isEmpty || name.length > 60) {
        return (null, 'Every line needs a name of up to 60 characters.');
      }
      if (name.contains('/') || name.startsWith('__')) {
        return (null, 'A line name cannot hold a slash or start with __.');
      }
      if (out.containsKey(name)) return (null, 'Two lines are named "$name".');
      if (l.isText) {
        final text = l.value.text.trim();
        if (text.isEmpty || text.length > 120) {
          return (null, 'Value \"$name\" needs text of up to 120 characters.');
        }
        out[name] = text;
        continue;
      }
      final number = int.tryParse(l.value.text.trim().replaceAll(',', ''));
      if (number == null || number < 0) {
        return (null, 'Line "$name" needs a whole number, 0 or more.');
      }
      out[name] = number;
    }
    if (out.isEmpty) return (null, 'Add at least one record or value to report.');
    return (out, null);
  }

  /// What differs from the counted figures, for the Directors to see.
  List<String> _adjustments(Map<String, dynamic> typed) => [
        for (final e in typed.entries)
          if (!_counted.containsKey(e.key))
            '${e.key} (added)'
          else if (_counted[e.key] != e.value)
            '${e.key} (edited)',
        for (final k in _counted.keys)
          if (!typed.containsKey(k)) '$k (removed)',
      ];

  Future<void> _release(List<DirectorReport> existing) async {
    final messenger = ScaffoldMessenger.of(context);
    final account = context.read<AuthProvider>().staffAccount;
    if (account == null) return;
    void tell(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));
    final typeName = _typeName.text.trim();
    final key = DirectorReportType.keyFor(typeName);
    if (key == null) return tell('Name the report with at least 2 letters.');
    final period = _period.text.trim();
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,19}$').hasMatch(period)) {
      return tell(
        'The period can use letters, digits, dots and dashes, up to 20, '
        'with no spaces.',
      );
    }
    final (typed, problem) = _typedFigures();
    if (typed == null) return tell(problem!);
    final comments = [
      for (final c in _comments)
        if (c.text.trim().isNotEmpty) c.text.trim(),
    ];
    final note = comments.join('\n\n');
    if (note.length > 2000) {
      return tell('The comments together can be up to 2000 characters.');
    }
    final adjusted = _adjustments(typed);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          'Release the $typeName report for $period to the Directors? '
          '${adjusted.isEmpty ? '' : '${adjusted.length} line(s) differ from '
              'the counted figures and will be shown to them. '}'
          'It cannot be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Release'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    String message = 'Released to the Directors.';
    var released = false;
    try {
      await _reports.release(
        type: key,
        typeName: typeName,
        period: period,
        from: _from == null ? null : _isoDay(_from!),
        to: _to == null ? null : _isoDay(_to!),
        adjusted: adjusted,
        title: '$typeName report, $period',
        note: note,
        figures: typed,
        releasedByName: account.name,
        releasedByRole: account.role.name,
        existing: existing,
      );
      for (final c in _comments) {
        c.dispose();
      }
      _comments.clear();
      released = true;
    } on AppFailure catch (e) {
      message = e.message;
    }
    tell(message);
    if (mounted) setState(() => _busy = false);
    if (released && mounted) Navigator.of(context).maybePop();
  }
}
