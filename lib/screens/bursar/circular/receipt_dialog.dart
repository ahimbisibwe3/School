import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular_receipt.dart';
import 'receipt_rows.dart';

/// Tick what one student has brought. Returns the new record, or null.
Future<CircularReceipt?> showReceiptDialog(
  BuildContext context,
  String semester,
  ReceiptRow row,
) =>
    showDialog<CircularReceipt>(
      context: context,
      builder: (_) => _ReceiptDialog(semester: semester, row: row),
    );

class _ReceiptDialog extends StatefulWidget {
  final String semester;
  final ReceiptRow row;

  const _ReceiptDialog({required this.semester, required this.row});

  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<_ReceiptDialog> {
  late CircularReceipt _receipt = widget.row.saved ??
      CircularReceipt(
        semester: widget.semester,
        paymentNumber: widget.row.paymentNumber,
      );

  @override
  Widget build(BuildContext context) {
    final required = widget.row.required;
    return AlertDialog(
      title: Text(widget.row.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.row.paymentNumber} \u00b7 ${widget.row.classLabel}'),
            TextButton.icon(
              onPressed: () => setState(() {
                for (final r in required) {
                  _receipt = _receipt.with_(r.id, true);
                }
              }),
              icon: const Icon(Icons.done_all),
              label: const Text('Brought everything'),
            ),
            for (final r in required)
              CheckboxListTile(
                value: _receipt.has(r.id),
                title: Text(r.name),
                subtitle: Text(r.quantity),
                onChanged: (v) =>
                    setState(() => _receipt = _receipt.with_(r.id, v ?? false)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_receipt),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
