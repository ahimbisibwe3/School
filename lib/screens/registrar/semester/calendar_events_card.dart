import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/calendar_event.dart';
import '../../../data/models/timetable_enums.dart';
import '../../../data/repositories/calendar_event_repository.dart';

part 'calendar_event_dialog.dart';

/// The Registrar's dated exams, activities and holidays. Phones remind
/// students, parents and tutors of the first two, and skip lessons on a
/// holiday.
class CalendarEventsCard extends StatefulWidget {
  const CalendarEventsCard({super.key});

  @override
  State<CalendarEventsCard> createState() => _CalendarEventsCardState();
}

class _CalendarEventsCardState extends State<CalendarEventsCard> {
  final _repository = CalendarEventRepository();
  late final _stream = _repository.watchFrom(DateTime.now());

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _add() async {
    final event = await showDialog<CalendarEvent>(
      context: context,
      builder: (_) => const _CalendarEventDialog(),
    );
    if (event == null) return;
    try {
      await _repository.add(event);
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    }
  }

  Future<void> _delete(CalendarEvent event) async {
    try {
      await _repository.delete(event.id);
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    }
  }

  static String _when(CalendarEvent e) {
    final day = DateFormat('EEE d MMM yyyy');
    final range = e.endDate == e.date
        ? day.format(e.date)
        : '${day.format(e.date)} to ${day.format(e.endDate)}';
    final start = e.start;
    if (start == null) return range;
    final time = '${(start ~/ 60).toString().padLeft(2, '0')}:'
        '${(start % 60).toString().padLeft(2, '0')}';
    return '$range, $time';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exams, activities and holidays',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Phones remind people of exams and activities, and stay quiet '
              'about lessons on a holiday. Give each a real date.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            StreamBuilder<List<CalendarEvent>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Could not load the calendar.'),
                  );
                }
                final events = snap.data;
                if (events == null) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(),
                  );
                }
                if (events.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Nothing coming up.'),
                  );
                }
                return Column(
                  children: [
                    for (final e in events)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(e.title),
                        subtitle: Text(
                          '${e.kind.label} · ${_when(e)} · '
                          '${e.audience.label}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(e),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add to the calendar'),
              onPressed: _add,
            ),
          ],
        ),
      ),
    );
  }
}
