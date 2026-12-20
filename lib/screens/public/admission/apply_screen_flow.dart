// ignore_for_file: invalid_use_of_protected_member

part of 'apply_screen.dart';

extension _ApplyFlow on _ApplyScreenState {
  /// Not after sending, and not before the form has loaded or been used.
  void _keepDraft() {
    if (_reference != null || _intakes == null || !_form.hasContent) return;
    AdmissionDraftStore.save(_form.toDraft(), _step);
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final intakes = await _api.openIntakes();
      final payment = await _api.paymentDetails();
      final saved = _draftChecked ? null : await AdmissionDraftStore.load();
      if (!mounted) return;
      _draftChecked = true;
      setState(() {
        _intakes = intakes;
        _payment = payment;
        if (saved != null) {
          _form.restoreDraft(saved.form);
          // The photo and documents are not kept, and steps 2 and 3 check
          // for them, so start again from the personal details.
          _step = saved.step > 1 ? 1 : saved.step;
          _restored = _form.hasContent;
        }
        if (!intakes.any((i) => i.id == _form.intake)) _form.intake = null;
        if (intakes.length == 1) _form.intake = intakes.first.id;
        // A way of paying the Bursar has since taken away.
        final offered = {for (final to in payment.methods) to.method};
        if (_form.payMethod != 'school' && !offered.contains(_form.payMethod)) {
          _form.payMethod = 'school';
        }
      });
    } on AdmissionFailure catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  void _goTo(int step) {
    setState(() {
      _step = step;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _keepDraft();
  }

  void _next() {
    final problem = _form.problem(_step);
    if (problem != null) {
      setState(() => _error = UnknownFailure(problem));
    } else if (_step < 3) {
      _goTo(_step + 1);
    } else {
      _send();
    }
  }

  /// Going back moves a step; leaving a started form asks first.
  Future<void> _back() async {
    if (_step > 0) {
      _goTo(_step - 1);
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave the application?'),
        content: const Text(
          'What you have typed is kept on this device for next time. Your '
          'photo and documents are not, so you will add them again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }
}
