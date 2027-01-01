part of 'bursar_fee_detail_screen.dart';

extension _BursarFeeDetailActions on _BursarFeeDetailScreenState {
  Future<void> _recordPayment() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaymentDialog(
        repository: _repository,
        feeId: _feeId,
      ),
    );
  }

  Future<void> _editTuition(StudentFee fee) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TuitionDialog(repository: _repository, fee: fee),
    );
  }

  /// Re-check latest figures first.
  Future<void> _clearanceSlip() async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    try {
      final feeId = _feeId;
      final paymentNumber = feeId.substring(0, feeId.indexOf('_'));
      final records = await _repository.recordsFor(paymentNumber);
      if (!mounted) return;
      final matches = records.where((r) => r.id == feeId);
      if (matches.isEmpty) {
        say('This fee record no longer exists.');
        return;
      }
      final fee = matches.first;
      final signer = context.read<AuthProvider>().staffAccount;
      final owing = owingUpTo(fee, records);
      if (owing.isNotEmpty) {
        say('Not cleared. Balance due for ${owing.map((r) => 'Year ${r.year} '
            'Semester ${r.semester}: ${formatUgx(r.balance)}').join('; ')}');
        return;
      }
      await saveToPhone(
        context,
        'clearance-${fee.paymentNumber}-Y${fee.year}S${fee.semester}.pdf',
        clearancePdf(
          fee,
          DateTime.now(),
          // Only the Bursar signs; an assistant's copy is signed by hand.
          signerName: signer?.role == UserRole.bursar ? signer!.name : null,
          signerPosition: signer?.positionLabel ?? 'Bursar',
        ),
      );
    } on AppFailure catch (e) {
      say(e.message);
    }
  }
}
