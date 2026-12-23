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

  Future<void> _find() async {
    _lookedUp = _admissionNumber.text.trim();
    final problem = AdmissionNumber.basicError(_admissionNumber.text);
    if (problem != null) {
      setState(() => _error = UnknownFailure(problem));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _lookupNote = null;
    });
    try {
      final student = await StudentRepository().findByAdmissionNumber(_admissionNumber.text);
      final number = await FeeRepository().numberFor(_admissionNumber.text);
      if (!mounted) return;
      setState(() {
        if (number != null) _number.text = number;
        if (student == null) {
          _lookupNote = 'Not admitted yet. Enter the details below.';
        } else {
          _name.text = student.name;
          // Another semester keeps the one chosen; only a new record takes
          // the class from the admission record.
          if (widget.from == null) {
            _track = student.programType;
            _year = student.year;
            _semester = student.semester;
            _pickerVersion++;
          }
          _student = student;
          _lookupNote = 'Admission record found.';
        }
      });
      if (student != null) _loadProfile(_admissionNumber.text);
      _fillTuition();
      if (StudentFee.numberError(_number.text) == null) await _loadBalance();
    } catch (_) {
      if (mounted) {
        setState(() => _error = const UnknownFailure(
            'Could not look up the student. Check your connection.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
