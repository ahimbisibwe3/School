part of 'director_staff_screen.dart';

extension _DirectorStaffScreenStateStaffList on _DirectorStaffScreenState {
  Widget _groupList(
    StaffGroup group,
    List<StaffAccount> all,
    List<StaffAccount> current,
    List<StaffAccount> gone,
    bool leading,
  ) {
    // Only the Registrar and Bursar terminations wait for approval here.
    final approvals =
        group == StaffGroup.registrar || group == StaffGroup.bursar;
    return ListView(
      children: [
        if (approvals)
          StaffTerminationsCard(
            people: all,
            me: context.watch<AuthProvider>().staffAccount,
            leading: leading,
            forDirectors: false,
          ),
        if (current.isEmpty && gone.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Nobody here yet.')),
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
                if (leading)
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
            trailing: leading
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
