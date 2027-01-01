// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'bursar_add_fee_screen.dart';

extension _BursarAddFeeActions on _BursarAddFeeScreenState {
  /// Fills in the saved tuition of the chosen class, unless one was typed.
  Future<void> _fillTuition() async {
    final track = _track;
    final year = _year;
    final semester = _semester;
    if (_tuition.text != _filled) return;
    // Another class's amount must not stay behind.
    _tuition.text = _filled = '';
    if (track == null || year == null || semester == null) return;
    try {
      final saved =
          await FeeRepository().savedClassTuition(track, year, semester);
      if (saved == null ||
          !mounted ||
          _tuition.text.isNotEmpty ||
          track != _track ||
          year != _year ||
          semester != _semester) {
        return;
      }
      _tuition.text = _filled = saved.toString();
    } on AppFailure {
      // The Bursar can type it.
    }
  }

  /// A typed admission number that looks right is looked up once; typing a
  /// different one looks that one up. What it fills stays editable.
  void _lookUpTyped() {
    final typed = _admissionNumber.text.trim();
    if (_busy ||
        typed.isEmpty ||
        typed == _lookedUp ||
        AdmissionNumber.basicError(typed) != null) {
      return;
    }
    _find();
  }

  /// Looks at the student's records on file. With none, the balance the
  /// circulars show as behind becomes the starting figure (still editable).
  Future<void> _loadBalance() async {
    final code = StudentFee.normalizeNumber(_number.text);
    if (StudentFee.numberError(code) != null) {
      setState(() =>
          _error = const UnknownFailure('Enter the payment code first.'));
      return;
    }
    try {
      final repo = FeeRepository();
      final records = await repo.recordsFor(code);
      final owed = records.isEmpty ? await repo.openingBalanceFor(code) : 0;
      if (!mounted) return;
      setState(() {
        _error = null;
        _records = records;
        _brought.text = owed > 0 ? owed.toString() : '';
      });
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }
}
