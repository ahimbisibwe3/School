// ignore_for_file: invalid_use_of_protected_member
part of 'payment_dialog.dart';

extension _PaymentDialogStateIsCorrection on _PaymentDialogState {
  bool get _isCorrection => _method == PaymentMethod.correction;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.recordPayment(
        widget.feeId,
        FeePayment(
          amount: parseUgx(_amount.text, allowNegative: _isCorrection)!,
          method: _method,
          reference: _reference.text,
          paidAt: _paidAt,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on SentForApproval catch (e) {
      // Queued, not an error: close, so it cannot be sent twice.
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }
}
