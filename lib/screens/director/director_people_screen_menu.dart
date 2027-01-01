part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStateMenu on _DirectorPeopleScreenState {
  Widget _menu(StaffAccount s, PrincipalTermination? termination) =>
      PopupMenuButton<String>(
        onSelected: (choice) => switch (choice) {
          'resend' => _resend(s.email),
          'handOver' => _handOver(s),
          'code' => issueAccessCodeFor(context, uid: s.id, name: s.name),
          'toggle' => _toggle(s),
          'terminate' => s.role == UserRole.deputyPrincipal
              ? _proposeDeputy(s)
              : _propose(s),
          _ => _remove(s),
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'resend', child: Text('Resend invite')),
          if (s.role == UserRole.director && s.isActive) ...const [
            PopupMenuItem(value: 'handOver', child: Text('Hand over leading')),
            PopupMenuItem(value: 'remove', child: Text('Remove Director')),
          ],
          // The Principal: the Leading Director suspends, reinstates, issues a
          // code and proposes a termination, which the Directors then approve.
          if (s.role == UserRole.principal) ...[
            PopupMenuItem(
              value: 'toggle',
              child: Text(s.isActive ? 'Suspend' : 'Reinstate'),
            ),
            if (s.isActive)
              const PopupMenuItem(value: 'code', child: Text('New access code')),
            if (termination == null)
              const PopupMenuItem(
                value: 'terminate',
                child: Text('Terminate and replace'),
              ),
          ],
          if (s.role == UserRole.deputyPrincipal)
            PopupMenuItem(
              value: 'toggle',
              child: Text(s.isActive ? 'Suspend' : 'Reinstate'),
            ),
          if (s.role == UserRole.deputyPrincipal)
            const PopupMenuItem(value: 'terminate', child: Text('Terminate')),
          // The Leading Director issues codes for the other Directors.
          if (s.role == UserRole.director &&
              s.isActive &&
              !s.isLeadingDirector &&
              (context.read<AuthProvider>().staffAccount?.isLeadingDirector ??
                  false))
            const PopupMenuItem(value: 'code', child: Text('New access code')),
        ],
      );
}
