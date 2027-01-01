part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStateInviteMore on _DirectorPeopleScreenState {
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
}
