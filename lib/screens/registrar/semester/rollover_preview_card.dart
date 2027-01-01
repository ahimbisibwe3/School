import 'package:material_ui/material_ui.dart';

import '../../../core/utils/rollover_preview.dart';
import '../../../data/models/semester_calendar.dart';
import '../../../data/models/student_record.dart';

/// "N will move up, M held, and why", from the students as they are now. Held
/// statuses are set from the Students screen before the date.
class RolloverPreviewCard extends StatelessWidget {
  final SemesterCalendar calendar;

  /// Null while loading.
  final List<StudentRecord>? students;
  final bool failed;

  const RolloverPreviewCard({
    super.key,
    required this.calendar,
    required this.students,
    required this.failed,
  });

  @override
  Widget build(BuildContext context) {
    final list = students;
    final preview = list == null ? null : RolloverPreview.of(list);
    final when = calendar.nextStartsOn == null
        ? 'when the next semester starts'
        : 'on ${calendar.nextStartsOn}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Who moves up',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            if (failed)
              const Text('Could not load the students.')
            else if (preview == null)
              const Text('Loading...')
            else ...[
              Text(
                '${preview.moving} will move up one semester $when. '
                '${preview.heldTotal} will be held.',
              ),
              if (preview.held.isNotEmpty) const SizedBox(height: 8),
              for (final entry in preview.held.entries)
                Text('${entry.value} ${entry.key.label}'),
              const SizedBox(height: 8),
              Text(
                'To hold someone, change their status on the Students '
                'screen before the date.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
