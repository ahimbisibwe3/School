part of 'director_staff_screen.dart';

extension _DirectorStaffScreenStateStaffList on _DirectorStaffScreenState {
  Widget _staffList(List<StaffAccount> all, bool leading, String? myId) {
    // The Principal and the Directors have their own pages.
    final people = [
      for (final s in all)
        if (s.role != UserRole.director && s.role != UserRole.principal) s,
    ];
    final current = [
      for (final s in people)
        if (s.status != StaffStatus.terminated) s,
    ];
    final gone = [
      for (final s in people)
        if (s.status == StaffStatus.terminated) s,
    ];
    if (people.isEmpty) {
      return const Center(child: Text('No staff yet.'));
    }
    return ListView(
      children: [
        StaffTerminationsCard(
          people: all,
          me: context.watch<AuthProvider>().staffAccount,
          leading: leading,
          forDirectors: false,
        ),
        for (final s in current)
          // Tutors keep their own actions (suspend, terminate).
          if (s.isTutorOnly)
            _tutorRow(TutorAccount.fromStaff(s), leading)
          else
            ListTile(
            leading: ProfileAvatar(uid: s.id, name: s.name),
            title: Text(s.name),
            subtitle: Text(
              '${s.positionLabel}\n${s.email}'
              '${s.isActive ? '' : ' · Suspended'}',
            ),
            isThreeLine: true,
            trailing: _trailing(
              s.id,
              [
                // Only the Leading Director suspends.
                if (leading)
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(s.isActive ? 'Suspend' : 'Reactivate'),
                  ),
                // The Deputy goes through all the Directors, not one.
                if (leading && s.role != UserRole.deputyPrincipal)
                  const PopupMenuItem(
                    value: 'terminate',
                    child: Text('Terminate'),
                  ),
              ],
              (choice) =>
                  choice == 'toggle' ? _toggleStaff(s) : _terminateStaff(s),
            ),
          ),
        if (gone.isNotEmpty) const ListTile(title: Text('Terminated')),
        for (final s in gone)
          if (s.isTutorOnly)
            _goneTutorRow(TutorAccount.fromStaff(s), leading)
          else
            ListTile(
            leading: ProfileAvatar(uid: s.id, name: s.name),
            title: Text(s.name),
            subtitle: Text('${s.positionLabel}\n${s.email}'),
            isThreeLine: true,
            trailing: leading && s.role != UserRole.deputyPrincipal
                ? TextButton(
                    onPressed: _busyId == s.id
                        ? null
                        : () => _reinstateStaff(s),
                    child: const Text('Reinstate'),
                  )
                : null,
          ),
      ],
    );
  }
}
