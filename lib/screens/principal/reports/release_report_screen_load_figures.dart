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
        // Tutors are counted from the tutor list, not twice.
        staff: [for (final s in await _staff) if (!s.isTutorOnly) s],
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
}
