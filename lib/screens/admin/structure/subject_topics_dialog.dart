import 'package:material_ui/material_ui.dart';

part 'subject_topics_dialog_add.dart';

/// Edits subject topics; returns the list, or null.
class SubjectTopicsDialog extends StatefulWidget {
  final String subjectName;
  final List<String> topics;

  const SubjectTopicsDialog({
    super.key,
    required this.subjectName,
    required this.topics,
  });

  /// The rules allow at most this many topics in a subject.
  static const int maxTopics = 50;

  /// A readable limit for one topic name.
  static const int maxLength = 80;

  @override
  State<SubjectTopicsDialog> createState() => _SubjectTopicsDialogState();
}

class _SubjectTopicsDialogState extends State<SubjectTopicsDialog> {
  final _controller = TextEditingController();
  late final List<String> _topics = [...widget.topics];
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Topics: ${widget.subjectName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Split into topics so several tutors can share this subject. '
              'Leave empty if one tutor teaches all of it.',
            ),
            const SizedBox(height: 12),
            if (_topics.isEmpty)
              const Text(
                'No topics yet.',
                style: TextStyle(color: Colors.grey),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final t in _topics)
                    Chip(
                      label: Text(t),
                      onDeleted: () => setState(() => _topics.remove(t)),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLength: SubjectTopicsDialog.maxLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _add(),
                    decoration: InputDecoration(
                      labelText: 'Add a topic',
                      errorText: _error,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Add topic',
                  icon: const Icon(Icons.add),
                  onPressed: _add,
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_topics),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
