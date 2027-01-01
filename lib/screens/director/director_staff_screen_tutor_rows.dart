// ignore_for_file: invalid_use_of_protected_member
part of 'director_staff_screen.dart';

/// One tutor's row, shown on both tabs so the actions are the same.
extension _DirectorStaffScreenStateTutorRows on _DirectorStaffScreenState {
  Widget _tutorRow(TutorAccount t, bool leading) => ListTile(
        leading: ProfileAvatar(uid: t.id, name: t.name),
        title: Text(t.name),
        subtitle: Text('Tutor\n${t.email}${t.isActive ? '' : ' · Suspended'}'),
        isThreeLine: true,
        trailing: _trailing(
          t.id,
          [
            PopupMenuItem(
              value: 'toggle',
              child: Text(t.isActive ? 'Suspend' : 'Reactivate'),
            ),
            if (leading)
              const PopupMenuItem(value: 'terminate', child: Text('Terminate')),
          ],
          (choice) =>
              choice == 'toggle' ? _toggleTutor(t) : _terminateTutor(t),
        ),
      );

  Widget _goneTutorRow(TutorAccount t, bool leading) => ListTile(
        leading: ProfileAvatar(uid: t.id, name: t.name),
        title: Text(t.name),
        subtitle: Text(t.email),
        trailing: leading
            ? TextButton(
                onPressed:
                    _busyId == t.id ? null : () => _reinstateTutor(t),
                child: const Text('Reinstate'),
              )
            : null,
      );
}
