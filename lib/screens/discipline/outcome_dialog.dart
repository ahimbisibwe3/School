import 'package:material_ui/material_ui.dart';

import '../../data/models/discipline_report.dart';

/// Asks for the message the reporter will receive. Pops it, or null.
class OutcomeDialog extends StatefulWidget {
  final bool verify;

  const OutcomeDialog({super.key, required this.verify});

  @override
  State<OutcomeDialog> createState() => _OutcomeDialogState();
}

class _OutcomeDialogState extends State<OutcomeDialog> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _message.text.trim();
    return AlertDialog(
      title: Text(widget.verify ? 'Verify case' : 'Ignore report'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.verify
              ? 'The case goes on the student\'s profile and the student can '
                  'see it.'
              : 'The report is kept but does not reach the student\'s profile.'),
          TextField(
            controller: _message,
            decoration:
                const InputDecoration(labelText: 'Message to the reporter'),
            maxLength: DisciplineReport.maxOutcome,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: text.isEmpty ? null : () => Navigator.pop(context, text),
          child: Text(widget.verify ? 'Verify' : 'Ignore'),
        ),
      ],
    );
  }
}
