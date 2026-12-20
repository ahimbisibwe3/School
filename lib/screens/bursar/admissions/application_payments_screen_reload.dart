// ignore_for_file: invalid_use_of_protected_member
part of 'application_payments_screen.dart';

extension _ApplicationPaymentsScreenStateReload on _ApplicationPaymentsScreenState {
  Future<void> _reload() async {
    final next = _api.payments();
    setState(() => _records = next);
    // The builder shows any error.
    await next.then((_) {}, onError: (_) {});
  }

  Future<void> _decide(AdmissionRecord record, String decision) async {
    var reason = '';
    if (decision == 'reject') {
      final given = await askRejectReason(context);
      if (given == null) return;
      reason = given;
    } else if (!await confirmPayment(context, record, decision)) {
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var message = decision == 'reject' ? 'Payment rejected.' : 'Payment confirmed.';
    try {
      await _api.decidePayment(record, decision, reason: reason);
    } on AdmissionFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (!mounted) return;
    setState(() => _busy = false);
    await _reload();
  }

  Widget _card(AdmissionRecord r, bool isBursar) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.fullName,
                  style: Theme.of(context).textTheme.titleMedium),
              SelectableText(
                '${r.reference}\n'
                '${intakeTitle(r.intake)}\n'
                'Applicant: ${r.text('phone')}\n'
                '${methodLabel(r.method)}'
                '${r.transactionId.isEmpty ? '' : '\nTransaction ID: ${r.transactionId}\nPaid from: ${r.payerPhone}'}',
              ),
              // A refused payment's screenshot is removed, so it shows only
              // while there is something to check or it was confirmed.
              if (r.method != 'school' &&
                  (r.paymentStatus == 'awaiting' ||
                      r.paymentStatus == 'confirmed'))
                TextButton.icon(
                  onPressed: () => showPaymentProof(context, _api, r),
                  icon: const Icon(Icons.image_search),
                  label: const Text('View payment screenshot'),
                ),
              if (isBursar && r.paymentStatus != 'confirmed')
                Wrap(
                  spacing: 8,
                  children: [
                    if (r.paymentStatus == 'awaiting') ...[
                      ElevatedButton(
                        onPressed: _busy ? null : () => _decide(r, 'confirm'),
                        child: const Text('Confirm'),
                      ),
                      OutlinedButton(
                        onPressed: _busy ? null : () => _decide(r, 'reject'),
                        child: const Text('Reject'),
                      ),
                    ],
                    TextButton(
                      onPressed: _busy ? null : () => _decide(r, 'cash'),
                      child: const Text('Paid at the school'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
}
