import 'package:material_ui/material_ui.dart';

/// Returns the reason (may be blank), or null.
class RemovePostDialog extends StatefulWidget {
  const RemovePostDialog({super.key});

  @override
  State<RemovePostDialog> createState() => _RemovePostDialogState();
}

class _RemovePostDialogState extends State<RemovePostDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Remove this post?'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'It leaves the public space and its owner is told. The school '
              'keeps a record of it.',
            ),
            TextField(
              controller: _reason,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
              ),
              maxLength: 300,
              maxLines: 3,
              minLines: 1,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _reason.text.trim()),
            child: const Text('Remove'),
          ),
        ],
      );
}
