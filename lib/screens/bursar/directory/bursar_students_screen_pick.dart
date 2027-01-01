// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_students_screen.dart';

extension _BursarStudentsScreenStatePick on _BursarStudentsScreenState {
  FeePicker get _pick => _semester == null
      ? currentFeeOf
      : feeOfSemester(_semester!.year, _semester!.semester);

  Widget _body(BuildContext context, List<StudentEntry> all) {
    if (_query.trim().isNotEmpty) {
      return _studentList(context, StudentSearch.filter(all, _query));
    }
    final group = _set == null ? null : _groupFor(all, _set!);
    if (group == null) return _setList(context, all);
    return _setView(context, group);
  }

  SetGroup? _groupFor(List<StudentEntry> all, SetKey key) {
    for (final g in StudentListing.groupBySets(all)) {
      if (g.key == key) return g;
    }
    return null;
  }

  /// Once, after the saved set and class are read and the data is here.
  void _applyLastView(List<StudentEntry> all) {
    final last = _pending;
    if (last == null) return;
    _pending = null;
    final key = last.set;
    if (key != null && _groupFor(all, key) != null) {
      _set = key;
      _class = last.classType;
    }
  }

  /// The Registrar's badge reads a summary the Bursar's app keeps; fix any
  /// that is missing or out of date, once per visit.
  void _repairStatusSummaries(List<StudentEntry> all) {
    if (widget.readOnly || _reconciled) return;
    _reconciled = true;
    final fees = [for (final e in all) ...e.fees];
    FeeRepository().reconcileStatuses(fees);
  }

  void _openSet(SetKey key, [ProgramType? classType]) {
    setState(() {
      _set = key;
      _class = classType;
      _status = null;
      _range = BalanceRange.any;
      _semester = null;
    });
    LastView.save(widget.readOnly, _set, _class);
  }

  void _backToSets() {
    setState(() {
      _set = null;
      _class = null;
    });
    LastView.save(widget.readOnly, null, null);
  }

  void _pickClass(ProgramType? type) {
    setState(() => _class = type);
    LastView.save(widget.readOnly, _set, _class);
  }
}
