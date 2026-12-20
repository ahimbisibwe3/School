import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/semester_end.dart';
import '../../../data/repositories/trash_repository.dart';

/// Shows the "Semester ends on" date and lets the Registrar change it. The
/// Worker empties Trash the day after it.
class SemesterEndCard extends StatelessWidget {
  final TrashRepository repository;

  const SemesterEndCard({super.key, required this.repository});

  Future<void> _pick(BuildContext context, SemesterEnd current) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.date != null && !current.date!.isBefore(today)
          ? current.date!
          : today,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
      helpText: 'Semester ends on',
    );
    if (picked == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.setSemesterEnd(picked);
      messenger.showSnackBar(
        SnackBar(content: Text('Saved ${SemesterEnd.format(picked)}.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static String _describe(SemesterEnd end) {
    final left = end.daysLeft(DateTime.now());
    if (end.endsOn == null || left == null) {
      return 'No date set. Trash is not emptied until you set when the '
          'semester ends.';
    }
    final when = left > 1
        ? '$left days left'
        : left == 1
            ? 'tomorrow'
            : left == 0
                ? 'today'
                : 'passed';
    return 'Semester ends on ${end.endsOn} ($when). Trash is emptied the day '
        'after, and you get a reminder 3 days before.';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SemesterEnd>(
      stream: repository.watchSemester(),
      builder: (context, snapshot) {
        final end = snapshot.data ?? const SemesterEnd(null);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Semester end',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(snapshot.hasError
                    ? 'Could not load the date.'
                    : _describe(end)),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed:
                        snapshot.hasData ? () => _pick(context, end) : null,
                    child: Text(end.endsOn == null ? 'Set date' : 'Change date'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
