part of 'bursar_bulk_tuition_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _BursarBulkTuitionScreenStateHasClassMore on _BursarBulkTuitionScreenState {
  Future<void> _save() async {
    if (!_hasClass) {
      setState(() => _error =
          const UnknownFailure('Select the program, year and semester.'));
      return;
    }
    final lines = [for (final l in _lines) l.line];
    final requirements = [for (final r in _requirements) r.requirement];
    final problem = ClassSetup.problem(lines, [
      ...requirements,
      if (_isIntakeClass) for (final r in _newItems) r.requirement,
    ]);
    if (problem != null) {
      setState(() => _error = UnknownFailure(problem));
      return;
    }
    if ([..._requirements, if (_isIntakeClass) ..._newItems]
        .any((r) => r.needsPaperKind)) {
      setState(() => _error = const UnknownFailure(
          'Choose White moon or Ruled paper for Reams.'));
      return;
    }
    final tuition = ClassSetup.sum(lines);
    final before = _saved;
    // A slip of a zero or a digit is easy to make and costly to apply.
    if (before != null && before > 0 && (tuition - before).abs() * 100 > before * 30) {
      final go = await _confirmBigChange(before, tuition);
      if (!go || !mounted) return;
    }
    final load = _load;
    await _run(() async {
      await _repository.saveClassSetup(
        _track!,
        _year!,
        _semester!,
        ClassSetup(
          tuition: tuition,
          lines: lines,
          requirements: requirements,
          autoConfirm: _autoConfirm,
          newStudentItems: [
            if (_isIntakeClass) for (final r in _newItems) r.requirement,
          ],
        ),
      );
      if (!mounted || load != _load) return;
      setState(() {
        _saved = tuition;
        _editing = false;
        _note = 'Saved. Student records have not changed yet: tap Review '
            'change to apply it to them.';
      });
    });
  }
}
