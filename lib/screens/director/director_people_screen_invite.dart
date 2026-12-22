part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStateInvite on _DirectorPeopleScreenState {
  /// The positions this page can still invite: Director on the Directors
  /// page; the Principal and the Deputy, whichever is missing, on the
  /// Principal page.
  List<UserRole> _invitable(bool hasPrincipal, bool hasDeputy) =>
      widget.principal
          ? [
              if (!hasPrincipal) UserRole.principal,
              if (!hasDeputy) UserRole.deputyPrincipal,
            ]
          : [UserRole.director];

  Future<void> _invite(List<UserRole> roles) async {
    final messenger = ScaffoldMessenger.of(context);
    final email = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => InviteDialog(repository: _repository, roles: roles),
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
        consequence: 'They lose all Director access once every other '
            'Director has approved.',
      ),
    );
    if (termination == null || !mounted) return;
    if (!await confirmIdentity(context)) return;
    await _change(
      () async {
        final id = await _terminations.propose(
          staffUid: director.id,
          role: 'director',
          termination: termination,
        );
        await tellDirectors('staffterm_proposed', id);
      },
      'Sent to the other Directors for approval.',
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
