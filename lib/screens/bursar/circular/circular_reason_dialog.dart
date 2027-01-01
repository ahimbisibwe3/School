import 'package:material_ui/material_ui.dart';

/// Asks why a given circular is being corrected, so it is on record.
/// Returns null if cancelled.
Future<String?> askCorrectionReason(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Correct this circular'),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 200,
        decoration: const InputDecoration(
          labelText: 'What was wrong?',
          helperText: 'The student sees this reason with the date.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final reason = controller.text.trim();
            if (reason.isNotEmpty) Navigator.pop(context, reason);
          },
          child: const Text('Correct'),
        ),
      ],
    ),
  );
}
