import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular.dart';

typedef NewCircular = ({String semester, String title, String? copyFrom});

/// Asks for the month the semester starts and a title; offers to start from
/// the latest circular. Null if cancelled.
Future<NewCircular?> showNewCircularDialog(
  BuildContext context, {
  String? latest,
  required Set<String> taken,
}) {
  final semester = TextEditingController();
  final title = TextEditingController();
  var copy = latest != null;
  String? error;
  return showDialog<NewCircular>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('New circular'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: semester,
              decoration: const InputDecoration(
                labelText: 'Month the semester starts',
                hintText: '2027-09',
              ),
            ),
            TextField(
              controller: title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            if (latest != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Start from the $latest circular'),
                subtitle: const Text('Wording and fees; not the dates.'),
                value: copy,
                onChanged: (v) => setState(() => copy = v),
              ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final id = semester.text.trim();
              if (!Circular.isSemesterId(id)) {
                setState(
                  () => error =
                      'Use the month the semester starts, like 2027-09.',
                );
              } else if (taken.contains(id)) {
                setState(() => error = 'There is already a circular for $id.');
              } else if (title.text.trim().isEmpty) {
                setState(() => error = 'Give the circular a title.');
              } else {
                Navigator.pop(context, (
                  semester: id,
                  title: title.text.trim(),
                  copyFrom: copy ? latest : null,
                ));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}
