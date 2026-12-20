// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionScreenStateHasClass on _BursarBulkTuitionScreenState {
  bool get _hasClass => _track != null && _year != null && _semester != null;

  /// Runs [action], showing that it is working and why it failed.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await action();
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_hasClass) {
      setState(() => _error =
          const UnknownFailure('Select the program, year and semester.'));
      return;
    }
    final tuition = parseUgx(_tuition.text)!;
    final load = _load;
    await _run(() async {
      await _repository.saveClassTuition(_track!, _year!, _semester!, tuition);
      if (!mounted || load != _load) return;
      setState(() {
        _saved = tuition;
        _editing = false;
        _note = 'Saved. Student records have not changed yet: tap Review '
            'change to apply it to them.';
      });
    });
  }

  void _cancelEdit() => setState(() {
        _tuition.text = _saved.toString();
        _editing = false;
        _error = null;
      });
}
