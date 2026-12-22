// ignore_for_file: invalid_use_of_protected_member

part of 'director_people_screen.dart';

extension _DirectorPeopleRows on _DirectorPeopleScreenState {
  List<Widget> _peopleRows(
    StaffAccount? me,
    bool canInvite,
    List<StaffAccount> people,
    List<StaffAccount> shown,
    List<StaffAccount> removed,
  ) {
    return [
      if (!widget.principal && me != null && me.role == UserRole.director)
        StaffTerminationsCard(
          people: people,
          me: me,
          leading: canInvite,
          forDirectors: true,
        ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            widget.principal
                ? 'There is no Principal yet.'
                : 'There are no Directors yet.',
          ),
        ),
      for (final s in shown)
        ListTile(
          title: Text(s.name),
          subtitle: Text('${s.positionLabel}\n${s.email}'),
          isThreeLine: true,
          trailing: canInvite && s.id != me?.id ? _menu(s) : null,
        ),
      if (!widget.principal && canInvite && removed.isNotEmpty) ...[
        const ListTile(title: Text('Removed Directors')),
        for (final s in removed)
          ListTile(
            title: Text(s.name),
            subtitle: Text(s.email),
            trailing: TextButton(
              onPressed: () => _reinstate(s),
              child: const Text('Reinstate'),
            ),
          ),
      ],
      if (!widget.principal && me != null && me.role == UserRole.director)
        LeaderReplacementCard(me: me, people: people),
      // Room for the Invite button.
      const SizedBox(height: 88),
    ];
  }
}
