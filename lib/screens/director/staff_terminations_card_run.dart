// ignore_for_file: invalid_use_of_protected_member
part of 'staff_terminations_card.dart';

extension _StaffTerminationsCardStateRun on _StaffTerminationsCardState {
  Future<void> _run(Future<String> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String message;
    try {
      message = await action();
    } on AppFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _busy = false);
  }

  Future<bool> _confirm(String question) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(question),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes'),
            ),
          ],
        ),
      ) ??
      false;

  String _name(StaffTermination p) {
    for (final s in widget.people) {
      if (s.id == p.staffUid) return s.name;
    }
    return 'this person';
  }

  Future<void> _execute(StaffTermination p) async {
    if (!await _confirm('Terminate ${_name(p)}? This cannot be undone.')) {
      return;
    }
    if (!mounted || !await confirmIdentity(context)) return;
    await _run(() async {
      await _actions.execute(p);
      unawaited(AccessCleanup.cancel(p.staffUid));
      await tellDirectors('staffterm_executed', p.id);
      return '${_name(p)} has been terminated.';
    });
  }
}
