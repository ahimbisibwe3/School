// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionActions on _BursarBulkTuitionScreenState {
  Future<void> _chooseClass(
    ProgramType? track,
    int? year,
    int? semester,
  ) async {
    final load = ++_load;
    setState(() {
      _track = track;
      _year = year;
      _semester = semester;
      _saved = null;
      _editing = true;
      _loaded = true;
      _note = null;
      _error = null;
      _tuition.clear();
      _busy = _hasClass;
    });
    if (!_hasClass) return;
    try {
      final saved =
          await _repository.savedClassTuition(track!, year!, semester!);
      if (!mounted || load != _load) return;
      setState(() {
        _saved = saved;
        _editing = saved == null;
        _tuition.text = saved?.toString() ?? '';
        _busy = false;
      });
    } on AppFailure catch (e) {
      if (!mounted || load != _load) return;
      setState(() {
        _error = e;
        _loaded = false;
        _busy = false;
      });
    }
  }

  Future<void> _review() => _run(() async {
        final tuition = _saved!;
        final track = _track!;
        final year = _year!;
        final semester = _semester!;
        final records = await _repository.classRecords(track, year, semester);
        final changing = [
          for (final r in records)
            if (r.tuition != tuition) r,
        ];
        if (!mounted) return;
        if (changing.isEmpty) {
          setState(() => _note = records.isEmpty
              ? 'This class has no fee records yet.'
              : 'All ${records.length} records already have this tuition.');
          return;
        }
        final confirmed = await _confirm(records.length, changing, tuition);
        if (!confirmed || !mounted) return;
        // Records added or changed while the dialog was open are included.
        final latest = await _repository.classRecords(track, year, semester);
        final toChange = [
          for (final r in latest)
            if (r.tuition != tuition) r,
        ];
        await _repository.setClassTuition(toChange, tuition);
        if (mounted) {
          setState(() => _note = 'Updated ${toChange.length} records.');
        }
      });
}
