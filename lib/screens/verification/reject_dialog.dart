import 'package:material_ui/material_ui.dart';

/// Asks why. Returns the reason, or null if cancelled.
class RejectDialog extends StatefulWidget {
  const RejectDialog({super.key});

  @override
  State<RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<RejectDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reject request'),
        content: Form(
          key: _form,
          child: TextFormField(
            controller: _reason,
            decoration: const InputDecoration(labelText: 'Reason'),
            maxLength: 500,
            maxLines: 3,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Say why' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, _reason.text.trim());
              }
            },
            child: const Text('Reject'),
          ),
        ],
      );
}
