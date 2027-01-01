part of 'bursar_add_fee_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _BursarAddFeeActionsMore on _BursarAddFeeScreenState {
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
      _letterTuition = null;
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
      final promised =
          await FeeRepository().letterTuitionFor(_admissionNumber.text.trim());
      if (!mounted) return;
      setState(() => _letterTuition = promised);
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
}
