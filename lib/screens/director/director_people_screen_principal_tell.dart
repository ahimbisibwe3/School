// ignore_for_file: invalid_use_of_protected_member
part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStatePrincipalTell on _DirectorPeopleScreenState {
  /// Tells the other Directors what just happened. Best effort: the action
  /// itself has already been saved, so a failure here changes nothing.
  Future<void> _tell(String event, String proposalId) async {
    final api = NotificationApi();
    try {
      await api.directorEvent(event: event, proposalId: proposalId);
    } catch (_) {
      // The other Directors still see the proposal on the Principal page.
    } finally {
      api.close();
    }
  }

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

  Future<void> _toggle(StaffAccount principal) async {
    final suspend = principal.isActive;
    final verb = suspend ? 'Suspend' : 'Reinstate';
    if (!await _confirm('$verb ${principal.name}?')) return;
    if (!mounted || !await confirmIdentity(context)) return;
    await _run(() async {
      await _repository.setStatus(
        staffId: principal.id,
        status: suspend ? StaffStatus.suspended : StaffStatus.active,
      );
      if (suspend) unawaited(AccessCleanup.cancel(principal.id));
      return suspend
          ? '${principal.name} suspended.'
          : '${principal.name} reinstated.';
    });
  }

  Future<void> _propose(StaffAccount principal) async {
    final replacement = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const ReplacementDialog(),
    );
    if (replacement == null || !mounted) return;
    final termination = await showDialog<Termination>(
      context: context,
      builder: (_) => TerminateDialog(
        name: principal.name,
        consequence: '${replacement.$1} (${replacement.$2}) will replace them '
            'once every Director has approved.',
      ),
    );
    if (termination == null || !mounted) return;
    if (!await confirmIdentity(context)) return;
    await _run(() async {
      final id = await _actions.propose(
        principalUid: principal.id,
        replacementName: replacement.$1,
        replacementEmail: replacement.$2,
        termination: termination,
      );
      await _tell('termination_proposed', id);
      return 'Sent to the Directors for approval.';
    });
  }
}
