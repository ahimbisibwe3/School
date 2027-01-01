import 'package:material_ui/material_ui.dart';

/// Asks for a question or an answer. Null when cancelled or left empty.
Future<String?> questionTextDialog(
  BuildContext context, {
  required String title,
  required String action,
  required int maxLength,
  String initial = '',
}) async {
  var text = initial;
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        minLines: 3,
        maxLines: 8,
        maxLength: maxLength,
        onChanged: (value) => text = value,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(text),
          child: Text(action),
        ),
      ],
    ),
  );
  final trimmed = result?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}
