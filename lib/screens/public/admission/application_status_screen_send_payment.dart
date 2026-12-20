// ignore_for_file: invalid_use_of_protected_member
part of 'application_status_screen.dart';

extension _ApplicationStatusScreenStateSendPayment on _ApplicationStatusScreenState {
  Future<void> _sendPayment() async {
    if (!isValidPhone(_payer.text) ||
        !isValidTransactionId(_transaction.text)) {
      setState(() => _error = const UnknownFailure(
            'Check the number you paid from and the transaction ID.',
          ));
      return;
    }
    final proof = _proof;
    if (proof == null) {
      setState(() => _error = const UnknownFailure(
            'Attach a screenshot of your payment message.',
          ));
      return;
    }
    await _run(() async {
      // The screenshot first: the payment details are refused without it.
      await _api.resendPaymentProof(
        _reference.text.trim(),
        _phone.text.trim(),
        proof.name,
        proof.bytes,
      );
      await _api.sendPayment(
        _reference.text.trim(),
        _phone.text.trim(),
        PaymentClaim.mobile(
            _method, _payer.text.trim(), _transaction.text.trim()),
      );
      final state =
          await _api.status(_reference.text.trim(), _phone.text.trim());
      if (mounted) {
        setState(() {
          _state = state;
          _proof = null;
        });
      }
    });
  }

  /// Asks this phone to be told when the application changes. Best effort.
  Future<void> _notifyMe() => _run(() async {
        try {
          final service = NotificationService();
          if (!NotificationService.isSupported ||
              !await service.requestPermission()) {
            throw const AdmissionFailure(
              'Allow notifications for this app in your device settings.',
              0,
            );
          }
          final token = await service.getToken();
          if (token == null) {
            throw const AdmissionFailure(
              'This device cannot receive notifications right now.',
              0,
            );
          }
          await _api.registerDevice(
              _reference.text.trim(), _phone.text.trim(), token);
          if (mounted) setState(() => _notifyOn = true);
        } on AdmissionFailure {
          rethrow;
        } catch (_) {
          throw const AdmissionFailure(
            'Could not turn notifications on. Try again.',
            0,
          );
        }
      });

  void _downloadReceipt(AdmissionReceipt r) {
    final at = r.confirmedAt?.toLocal();
    saveToPhone(
      context,
      'Receipt ${r.reference}.pdf',
      buildAdmissionPdf(
        title: 'Application fee receipt',
        rows: [
          ('Reference number', r.reference),
          ('Received from', r.fullName),
          ('Amount', 'UGX ${r.amount}'),
          ('Method', methodLabel(r.method)),
          if (r.transactionId.isNotEmpty) ('Transaction ID', r.transactionId),
          if (at != null) ('Confirmed on', isoDate(at)),
        ],
      ),
    );
  }
}
