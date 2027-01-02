part of 'reminders_screen.dart';

/// What to remember, and optionally when to be notified.
class _ReminderDialog extends StatefulWidget {
  const _ReminderDialog();

  @override
  State<_ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<_ReminderDialog> {
  final _text = TextEditingController();
  DateTime? _at;
  String? _problem;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _at ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at ?? now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _at = DateTime(day.year, day.month, day.day, time.hour, time.minute);
      _problem = null;
    });
  }

  void _save() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    if (_at != null && !_at!.isAfter(DateTime.now())) {
      setState(() => _problem = 'Choose a time that is still to come.');
      return;
    }
    Navigator.of(context).pop((text: text, at: _at));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New reminder'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              maxLength: Reminder.maxLength,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(labelText: 'Remind me to'),
            ),
            TextButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.schedule),
              label: Text(
                _at == null ? 'Notify me at... (optional)' : reminderTime(_at!),
              ),
            ),
            if (_at != null)
              TextButton(
                onPressed: () => setState(() {
                  _at = null;
                  _problem = null;
                }),
                child: const Text('No notification'),
              ),
            if (_problem != null)
              Text(_problem!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
