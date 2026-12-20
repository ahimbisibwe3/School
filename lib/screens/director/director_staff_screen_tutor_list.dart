part of 'director_staff_screen.dart';

extension _DirectorStaffScreenStateTutorList on _DirectorStaffScreenState {
  Widget _tutorList(List<TutorAccount> all, bool leading) {
    final current = [
      for (final t in all)
        if (t.status == AccountStatus.active ||
            t.status == AccountStatus.suspended)
          t,
    ];
    final gone = [
      for (final t in all)
        if (t.status == AccountStatus.terminated) t,
    ];
    if (current.isEmpty && gone.isEmpty) {
      return const Center(child: Text('No tutors yet.'));
    }
    return ListView(
      children: [
        for (final t in current)
          ListTile(
            leading: ProfileAvatar(uid: t.id, name: t.name),
            title: Text(t.name),
            subtitle: Text('${t.email}${t.isActive ? '' : ' · Suspended'}'),
            trailing: _trailing(
              t.id,
              [
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(t.isActive ? 'Suspend' : 'Reactivate'),
                ),
                if (leading)
                  const PopupMenuItem(
                    value: 'terminate',
                    child: Text('Terminate'),
                  ),
              ],
              (choice) =>
                  choice == 'toggle' ? _toggleTutor(t) : _terminateTutor(t),
            ),
          ),
        if (gone.isNotEmpty) const ListTile(title: Text('Terminated')),
        for (final t in gone)
          ListTile(
            leading: ProfileAvatar(uid: t.id, name: t.name),
            title: Text(t.name),
            subtitle: Text(t.email),
            trailing: leading
                ? TextButton(
                    onPressed: _busyId == t.id
                        ? null
                        : () => _reinstateTutor(t),
                    child: const Text('Reinstate'),
                  )
                : null,
          ),
      ],
    );
  }
}
