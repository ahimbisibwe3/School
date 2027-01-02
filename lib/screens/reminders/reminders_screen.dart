import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/models/reminder.dart';
import '../../data/repositories/reminder_repository.dart';
import '../../data/services/notification_service.dart';
import '../../widgets/common/reminders_card.dart';

part 'reminder_dialog.dart';

/// Opened from the side drawer: the person's reminders, and a button to add
/// one.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RemindersScreen()),
      );

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final _repository = ReminderRepository();

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    final made = await showDialog<({String text, DateTime? at})>(
      context: context,
      builder: (_) => const _ReminderDialog(),
    );
    if (made == null) return;
    // Saved on the phone at once and sent when there is a connection.
    unawaited(
      _repository.add(made.text, made.at).catchError((_) {
        messenger.showSnackBar(
          const SnackBar(content: Text('The reminder could not be saved.')),
        );
      }),
    );
    if (made.at != null) unawaited(_allowNotifications());
  }

  /// This phone must be registered to be notified.
  Future<void> _allowNotifications() async {
    try {
      await NotificationService().registerDevice();
    } catch (_) {
      // The reminder still shows on the welcome screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add a reminder',
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: const [
          Text('Each one shows on your welcome screen until you mark it done.'),
          SizedBox(height: 12),
          RemindersCard(),
        ],
      ),
    );
  }
}
