part of 'departed_tutors_screen.dart';

class _DepartedTile extends StatelessWidget {
  final TutorAccount tutor;
  final AccountExitRepository exits;
  final VoidCallback onSignOff;

  const _DepartedTile({
    required this.tutor,
    required this.exits,
    required this.onSignOff,
  });

  @override
  Widget build(BuildContext context) {
    final ending = tutor.termination;
    final when = ending?.at == null
        ? ''
        : ' · ${DateFormat.yMMMd().format(ending!.at!)}';
    return ExpansionTile(
      title: Text(tutor.name),
      subtitle: Text('${ending?.reason.label ?? 'Left'}$when'),
      trailing: tutor.isAuditReviewed
          ? const AppIcon(AppIcons.checkMarkButton, color: Colors.green)
          : const AppIcon(AppIcons.hourglassNotDone, color: Colors.orange),
      children: [
        _WorkPanel(tutor: tutor, exits: exits, onSignOff: onSignOff),
      ],
    );
  }
}
