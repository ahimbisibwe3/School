import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';

part 'payment_dialogs_show_payment_proof.dart';

/// Null when cancelled. The applicant sees the reason.
Future<String?> askRejectReason(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _ReasonDialog());

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reject this payment'),
        content: TextField(
          controller: _reason,
          maxLength: 200,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Reason (the applicant sees it)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _reason.text.trim().length < 2
                ? null
                : () => Navigator.pop(context, _reason.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      );
}
