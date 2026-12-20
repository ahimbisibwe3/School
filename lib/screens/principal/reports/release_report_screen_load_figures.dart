// ignore_for_file: invalid_use_of_protected_member
part of 'release_report_screen.dart';

extension _ReleaseReportScreenStateLoadFigures on _ReleaseReportScreenState {
  Future<Map<String, int>> _loadFigures() async {
    if (_type == DirectorReportType.financial) {
      return FinancialFigures.figures(await _fees);
    }
    if (_type == DirectorReportType.staff) {
      return StaffFigures.figures(
        staff: await _staff,
        tutors: await _tutors,
      );
    }
    final students = await _students;
    if (_type == DirectorReportType.academic) {
      return AcademicReport.figures(students);
    }
    if (_type == DirectorReportType.lifecycle) {
      return LifecycleFigures.figures(
        students: students,
        changes: await _changes,
        period: _period,
      );
    }
    return DisciplineFigures.figures(
      cases: await _cases,
      pendingReports: await _pending,
      students: students,
      period: _period,
    );
  }

  void _choose({DirectorReportType? type, String? period}) {
    setState(() {
      _type = type ?? _type;
      _period = period ?? _period;
      _figures = _loadFigures();
    });
  }

  Future<void> _release(
    Map<String, int> figures,
    List<DirectorReport> existing,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final account = context.read<AuthProvider>().staffAccount;
    if (account == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          'Release the ${_type.label.toLowerCase()} report for $_period '
          'to the Directors? It cannot be changed.',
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
        type: _type,
        period: _period,
        title: '${_type.label} report, $_period',
        note: _note.text.trim(),
        figures: figures,
        releasedByName: account.name,
        releasedByRole: account.role.name,
        existing: existing,
      );
      _note.clear();
      released = true;
    } on AppFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _busy = false);
    if (released && mounted) Navigator.of(context).maybePop();
  }
}
