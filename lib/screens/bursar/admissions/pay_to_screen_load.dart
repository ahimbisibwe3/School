// ignore_for_file: invalid_use_of_protected_member
part of 'pay_to_screen.dart';

extension _PayToScreenStateLoad on _PayToScreenState {
  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final details = await _api.paymentDetails();
      for (final to in details.methods) {
        _numbers[to.method]?.text = to.number;
        _names[to.method]?.text = to.name;
      }
      _loaded = true;
    } on AdmissionFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.savePaymentMethods([
        for (final n in _networks)
          if (_numbers[n]!.text.trim().isNotEmpty)
            (
              method: n,
              number: _numbers[n]!.text.trim(),
              name: _names[n]!.text.trim(),
            ),
      ]);
      messenger.showSnackBar(const SnackBar(content: Text('Saved.')));
      if (mounted) Navigator.of(context).maybePop();
    } on AdmissionFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _busy = false);
  }
}
