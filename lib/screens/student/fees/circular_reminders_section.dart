import 'package:material_ui/material_ui.dart';
import '../../../data/models/circular_reminder.dart';
import '../../../data/models/circular_reminder_view.dart';

/// Payment reminders the Bursar sent this student, newest first. Each shows
/// what was still owed on the day it was sent.
class CircularRemindersSection extends StatelessWidget {
  final List<ReminderView> reminders;

  const CircularRemindersSection(this.reminders, {super.key});

  static String _day(String? iso) =>
      iso == null || iso.length < 10 ? '' : iso.substring(0, 10);

  static String _ugx(int n) => 'UGX ${n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]},',
      )}';

  static String _items(List<PendingItem> items) =>
      items.map((i) => '${i.name} (${i.quantity})').join(', ');

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) return const SizedBox.shrink();
    final style = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text('Reminders', style: style.titleMedium),
        for (final r in reminders.reversed)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sent ${_day(r.sentAt)}', style: style.labelLarge),
                  if (r.tuitionOwed > 0)
                    Text('Tuition still to pay: ${_ugx(r.tuitionOwed)}'),
                  if (r.tuitionBehind > 0)
                    Text('Balance from before: ${_ugx(r.tuitionBehind)}'),
                  if (r.missing.isNotEmpty)
                    Text('Requirements still to bring: ${_items(r.missing)}'),
                  if (r.behind.isNotEmpty)
                    Text('Still owed from before: ${_items(r.behind)}'),
                  if (r.note.isNotEmpty) Text(r.note),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
