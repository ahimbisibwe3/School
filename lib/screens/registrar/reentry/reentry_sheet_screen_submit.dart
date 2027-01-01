// ignore_for_file: invalid_use_of_protected_member
part of 'reentry_sheet_screen.dart';

extension _ReentrySheetScreenStateSubmit on _ReentrySheetScreenState {
  Future<void> _submit() async {
    final set = num.tryParse(_set.text.trim());
    final intake = _intake;
    final year = _year;
    final semester = _semester;
    if (intake == null || year == null || semester == null) {
      setState(() => _error = 'Choose the intake and the class.');
      return;
    }
    if (set == null || set < 1) {
      setState(() => _error = 'Type the set, for example 16 or 15.5.');
      return;
    }
    if (_reason.text.trim().length < 2) {
      setState(() => _error = 'Type the reason.');
      return;
    }
    final confirmed = await confirmReentry(
      context,
      student: _s,
      number: AdmissionNumber.normalize(_number.text),
      set: set,
      year: year,
      semester: semester,
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.reenter(
        from: _s,
        newNumber: _number.text,
        intake: intake,
        setNumber: set,
        year: year,
        semester: semester,
        reason: _reason.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_s.name} re-entered as ${_number.text}.')),
      );
      context.pop();
    } on SentForApproval catch (e) {
      // Queued, not an error: leave the form so it cannot be sent twice.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      context.pop();
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onIntakeChanged(String? v) {
    final intakes = _intakes;
    if (intakes == null) return;
    setState(() {
      _intake = v;
      final set = intakes
          .where((i) => i.id == v)
          .map((i) => i.setFor(_s.programType))
          .firstOrNull;
      if (_kind == ReentryKind.returnFromLeave && set != null) {
        _set.text = Intake.formatSet(set);
      }
    });
    _suggestNumber();
  }

  void _onYearChanged(int? v) => setState(() {
        _classTouched = true;
        _year = v;
        _semester = 1;
      });

  void _onSemesterChanged(int? v) => setState(() {
        _classTouched = true;
        _semester = v;
      });
}
