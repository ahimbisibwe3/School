import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/reminder.dart';
import '../../data/repositories/reminder_repository.dart';

String reminderTime(DateTime at) => DateFormat('d MMM y, HH:mm').format(at);

/// The welcome screen's reminders, each until it is marked done. Nothing at
/// all when there are none.
class RemindersCard extends StatefulWidget {
  const RemindersCard({super.key});

  @override
  State<RemindersCard> createState() => _RemindersCardState();
}

class _RemindersCardState extends State<RemindersCard> {
  ReminderRepository? _repository;
  Stream<List<Reminder>>? _mine;

  @override
  void initState() {
    super.initState();
    try {
      _repository = ReminderRepository();
      _mine = _repository!.watchMine();
    } catch (_) {
      // No Firebase (a widget test): show nothing.
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Reminder>>(
      stream: _mine,
      builder: (context, snapshot) {
        final reminders = snapshot.data ?? const <Reminder>[];
        if (reminders.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            for (final r in reminders)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.alarm),
                  title: Text(r.text),
                  subtitle: r.remindAt == null
                      ? null
                      : Text(reminderTime(r.remindAt!)),
                  trailing: IconButton(
                    tooltip: 'Done',
                    icon: const Icon(Icons.check),
                    onPressed: () => _repository?.done(r.id),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
