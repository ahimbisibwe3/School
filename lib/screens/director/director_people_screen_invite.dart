part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStateInvite on _DirectorPeopleScreenState {
  Future<void> _invite(bool hasPrincipal, bool hasDeputy) async {
    final messenger = ScaffoldMessenger.of(context);
    final email = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => InviteDialog(
        repository: _repository,
        hasPrincipal: hasPrincipal,
        hasDeputy: hasDeputy,
      ),
    );
    if (email != null) {
      messenger.showSnackBar(SnackBar(content: Text('Invite sent to $email.')));
    }
  }

  Future<void> _resend(String email) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Invite sent to $email.';
    try {
      await _repository.resendInvite(email);
    } on AppFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _change(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = done;
    try {
      await action();
    } on AppFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handOver(StaffAccount to) async {
    final yes = await confirmAction(
      context,
      'Make ${to.name} the Leading Director? You will no longer lead.',
    );
    if (!yes || !mounted) return;
    await _change(
      () async {
        await _leadership.handOver(to.id);
        await tellDirectors('leader_handed_over', to.id);
      },
      '${to.name} is now the Leading Director.',
    );
  }

  Future<void> _remove(StaffAccount director) async {
    final termination = await showDialog<Termination>(
      context: context,
      builder: (_) => TerminateDialog(
        name: director.name,
        consequence: 'They will lose all Director access.',
      ),
    );
    if (termination == null || !mounted) return;
    await _change(
      () async {
        await _leadership.removeDirector(director.id, termination);
        unawaited(AccessCleanup.cancel(director.id));
        await tellDirectors('director_removed', director.id);
      },
      '${director.name} was removed.',
    );
  }

  Future<void> _reinstate(StaffAccount director) async {
    final yes = await confirmAction(
      context,
      'Reinstate ${director.name} as a Director?',
    );
    if (!yes || !mounted) return;
    await _change(
      () async {
        await _leadership.reinstateDirector(director.id);
        await tellDirectors('director_reinstated', director.id);
      },
      '${director.name} is a Director again.',
    );
  }
}
