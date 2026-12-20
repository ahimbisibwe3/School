part of 'intake_card.dart';

extension IntakeCardState on IntakeCard {
  String get _state => intake.uhpabVerified
      ? 'UHPAB verified · admission closed for good'
      : intake.admissionOpen
          ? 'Admission open'
          : 'Admission closed';

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _editSets(BuildContext context) async {
    final sets = await askIntakeSets(context, intake);
    if (sets == null || !context.mounted) return;
    await _run(context, () => repository.setSets(intake, sets));
  }

  Future<void> _verify(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Mark ${intake.label} as verified?'),
        content: const Text(
          'Use after UHPAB has verified this intake. Admission closes '
          'permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Mark verified'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _run(context, () => repository.markVerified(intake));
  }
}
