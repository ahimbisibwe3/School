import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/semester_calendar.dart';
import '../../../data/models/semester_end.dart';
import '../../../data/repositories/semester_calendar_repository.dart';

part 'semester_calendar_card_row.dart';

/// The four dates, each with a button to set or change it. The semester end is
/// also when Trash is emptied (the same date as on the Trash screen).
class SemesterCalendarCard extends StatelessWidget {
  final SemesterCalendarRepository repository;
  final SemesterCalendar calendar;

  const SemesterCalendarCard({
    super.key,
    required this.repository,
    required this.calendar,
  });

  static DateTime _clamp(DateTime d, DateTime first, DateTime last) =>
      d.isBefore(first) ? first : (d.isAfter(last) ? last : d);

  Future<void> _pick(BuildContext context, CalendarDate field) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // The next semester starts after today, since students move up that day.
    final first = field == CalendarDate.nextStartsOn
        ? DateTime(today.year, today.month, today.day + 1)
        : DateTime(today.year - 2, today.month, today.day);
    final last = DateTime(today.year + 3, today.month, today.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _clamp(calendar.dateOf(field) ?? first, first, last),
      firstDate: first,
      lastDate: last,
      helpText: field.label,
    );
    if (picked == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final problem = calendar.check(field, picked, today);
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    try {
      await repository.setDate(field, picked);
      messenger.showSnackBar(
        SnackBar(content: Text('Saved ${SemesterEnd.format(picked)}.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dates', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            _row(context, CalendarDate.startsOn),
            _row(context, CalendarDate.endsOn),
            const SizedBox(height: 8),
            _row(context, CalendarDate.nextStartsOn),
            _row(context, CalendarDate.nextEndsOn),
            const SizedBox(height: 8),
            Text(_note),
            const SizedBox(height: 8),
            Text(
              'Trash is emptied the day after this semester ends.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
