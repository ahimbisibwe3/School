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
        for (final t in current) _tutorRow(t, leading),
        if (gone.isNotEmpty) const ListTile(title: Text('Terminated')),
        for (final t in gone) _goneTutorRow(t, leading),
      ],
    );
  }
}
