// ignore_for_file: invalid_use_of_protected_member
part of 'release_report_screen.dart';

extension _ReleaseReportScreenStateLoadFiguresRelease on _ReleaseReportScreenState {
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
