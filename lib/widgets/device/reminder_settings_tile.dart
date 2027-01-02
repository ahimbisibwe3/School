import 'package:material_ui/material_ui.dart';

import '../../data/models/reminder_settings.dart';
import '../../data/services/lesson_alarm_service.dart';
import '../../data/services/reminder_sync.dart';

/// Settings entry for the alarms this phone sets itself: lessons, exams and
/// activities, each switchable, and how early to be told. On by default.
class ReminderSettingsTile extends StatelessWidget {
  const ReminderSettingsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.notifications_active_outlined),
      title: const Text('Reminders'),
      subtitle: const Text('Lessons, exams and activities on this phone'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => const _ReminderDialog(),
      ),
    );
  }
}

class _ReminderDialog extends StatefulWidget {
  const _ReminderDialog();

  @override
  State<_ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<_ReminderDialog> {
  ReminderSettings? _settings;

  @override
  void initState() {
    super.initState();
    ReminderSettings.load().then((s) {
      if (mounted) setState(() => _settings = s);
    });
  }

  Future<void> _change(ReminderSettings next) async {
    setState(() => _settings = next);
    await next.save();
    // Turning one on needs Android's permission to show notifications.
    if (next.anyOn) await LessonAlarmService.askPermission();
    // The welcome screen plans the alarms again with the new choices.
    ReminderSync.refresh.value++;
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    return AlertDialog(
      title: const Text('Reminders'),
      content: s == null
          ? const SizedBox(
              height: 64,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Lessons'),
                    value: s.lessons,
                    onChanged: (v) => _change(s.copyWith(lessons: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Exams'),
                    value: s.exams,
                    onChanged: (v) => _change(s.copyWith(exams: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Activities'),
                    value: s.activities,
                    onChanged: (v) => _change(s.copyWith(activities: v)),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: s.leadMinutes,
                    decoration: const InputDecoration(
                      labelText: 'Tell me before it starts',
                    ),
                    items: [
                      for (final m in ReminderSettings.leadChoices)
                        DropdownMenuItem(
                          value: m,
                          child: Text(m == 60 ? '1 hour' : '$m minutes'),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) _change(s.copyWith(leadMinutes: v));
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Reminders are set on this phone from the published '
                    'timetable. A change the school makes reaches you the '
                    'next time you open the app. Exams and activities '
                    'without a time are announced at 7 in the morning.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
