// ignore_for_file: invalid_use_of_protected_member
part of 'deputy_termination_card.dart';

extension _DeputyTerminationCardStateRun on _DeputyTerminationCardState {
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

  Future<void> _propose(StaffAccount deputy) async {
    final termination = await showDialog<Termination>(
      context: context,
      builder: (_) => TerminateDialog(
        name: deputy.name,
        consequence: 'They lose all access once every Director has approved.',
      ),
    );
    if (termination == null || !mounted) return;
    if (!await confirmIdentity(context)) return;
    await _run(() async {
      await _actions.propose(deputyUid: deputy.id, termination: termination);
      return 'Sent to the Directors for approval.';
    });
  }

  Future<void> _execute(DeputyTermination proposal) async {
    if (!await _confirm('Terminate the Deputy? This cannot be undone.')) {
      return;
    }
    await _run(() async {
      await _actions.execute(proposal);
      unawaited(AccessCleanup.cancel(proposal.deputyUid));
      return 'The Deputy has been terminated.';
    });
  }
}
