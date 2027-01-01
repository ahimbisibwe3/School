part of 'student_status_change.dart';

/// Asks why a course is terminated. The reason is kept on the archived record
/// with the date and who did it. Null if cancelled.
Future<String?> _askTerminationReason(
  BuildContext context,
  StudentRecord student,
) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        final reason = controller.text.trim();
        return AlertDialog(
          title: const Text('Terminate course?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${student.name} will be archived and blocked from the app. '
                'Their records stay in the Archive.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  reason.length < 2 ? null : () => Navigator.of(c).pop(reason),
              child: const Text('Terminate'),
            ),
          ],
        );
      },
    ),
  );
}
