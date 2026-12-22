// ignore_for_file: invalid_use_of_protected_member

part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStatePrincipalExecute on _DirectorPeopleScreenState {
  Future<void> _execute(PrincipalTermination proposal) async {
    if (!await _confirm(
        'Terminate the Principal and appoint ${proposal.replacementName}? '
        'This cannot be undone.')) {
      return;
    }
    if (!mounted || !await confirmIdentity(context)) return;
    await _run(() async {
      final emailed = await _actions.execute(proposal);
      unawaited(AccessCleanup.cancel(proposal.principalUid));
      await _tell('termination_executed', proposal.id);
      return emailed
          ? 'Done. Invite sent to ${proposal.replacementEmail}.'
          : 'Done, but the invite email failed. Use "Resend invite".';
    });
  }

  List<Widget> _proposalWidgets(
    PrincipalTermination p,
    List<String> directors,
    StaffAccount? me,
    bool leading,
  ) =>
      [
        const Divider(height: 32),
        const Text('Termination waiting for approval'),
        Text('Reason: ${p.reason.label}'),
        if (p.note.isNotEmpty) Text('Note: ${p.note}'),
        Text('Replacement: ${p.replacementName} (${p.replacementEmail})'),
        Text('Approved: ${p.approvedBy(directors)} of ${directors.length} '
            'Directors'),
        const SizedBox(height: 16),
        if (me != null && !p.approvals.contains(me.id))
          ElevatedButton(
            onPressed: _busy
                ? null
                : () async {
                    if (!await _confirm('Approve this termination?')) return;
                    if (!context.mounted || !await confirmIdentity(context)) return;
                    await _run(() async {
                      await _actions.approve(p.id);
                      await _tell('termination_approved', p.id);
                      return 'Your approval is recorded.';
                    });
                  },
            child: const Text('Approve'),
          ),
        if (leading && p.isUnanimous(directors))
          ElevatedButton(
            onPressed: _busy ? null : () => _execute(p),
            child: const Text('Terminate now'),
          ),
        if (leading)
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                      await _actions.cancel(p.id);
                      await _tell('termination_cancelled', p.id);
                      return 'Cancelled.';
                    }),
            child: const Text('Cancel this termination'),
          ),
      ];
}
