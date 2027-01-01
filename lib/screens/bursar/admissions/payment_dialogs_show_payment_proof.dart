part of 'payment_dialogs.dart';

/// Shows the screenshot of the payment message the applicant sent, so the
/// Bursar can compare it with the statement.
Future<void> showPaymentProof(
  BuildContext context,
  AdmissionApi api,
  AdmissionRecord record,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final Uint8List bytes;
  try {
    bytes = await api.paymentProofBytes(record.id);
  } on AdmissionFailure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InteractiveViewer(
              child: Image.memory(
                bytes,
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('This screenshot could not be shown.'),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
}

/// Asks the Bursar to be sure before a payment is marked as received, which
/// cannot be undone.
Future<bool> confirmPayment(
  BuildContext context,
  AdmissionRecord record,
  String decision,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Confirm this payment?'),
      content: Text(
        decision == 'cash'
            ? '${record.fullName} paid the application fee at the school. '
                'This cannot be undone.'
            : 'Check the school\'s ${methodLabel(record.method)} statement '
                'first: transaction ${record.transactionId}, UGX 50000, from '
                '${record.payerPhone}. This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
  return ok == true;
}
