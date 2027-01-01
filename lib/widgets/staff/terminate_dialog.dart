import 'package:material_ui/material_ui.dart';
import '../../data/models/termination.dart';

/// Asks why [name] is leaving. Returns null if cancelled.
class TerminateDialog extends StatefulWidget {
  final String name;
  final String consequence;

  const TerminateDialog({
    super.key,
    required this.name,
    required this.consequence,
  });

  @override
  State<TerminateDialog> createState() => _TerminateDialogState();
}

class _TerminateDialogState extends State<TerminateDialog> {
  final _note = TextEditingController();
  TerminationReason? _reason;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Terminate ${widget.name}?'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.consequence),
            DropdownButtonFormField<TerminationReason>(
              initialValue: _reason,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Reason'),
              items: [
                for (final r in TerminationReason.values)
                  DropdownMenuItem(value: r, child: Text(r.label)),
              ],
              onChanged: (r) => setState(() => _reason = r),
            ),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              maxLength: Termination.maxNote,
              minLines: 1,
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: _reason == null
                ? null
                : () => Navigator.pop(
                      context,
                      Termination(reason: _reason!, note: _note.text.trim()),
                    ),
            child: const Text('Terminate'),
          ),
        ],
      );
}
