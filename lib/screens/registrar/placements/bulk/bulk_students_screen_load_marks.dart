// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateLoadMarks on _BulkStudentsScreenState {
  String _marksKey(String admission, Object programType, int year, int semester) =>
      '$admission|$programType|$year|$semester';

  double? _markOf(StudentEntry e) {
    final s = e.student!;
    return _marks?[_marksKey(e.admissionNumber, s.programType, s.year, s.semester)];
  }

  /// Performance is the average of a student's coursework totals over the
  /// units of their own class; loaded the first time it is asked for.
  Future<void> _loadMarks() async {
    if (_marks != null || _marksLoading) return;
    setState(() => _marksLoading = true);
    try {
      final classes = {
        for (final e in _everyone)
          (e.student!.programType, e.student!.year, e.student!.semester),
      };
      final subjects = await StructureRepository().watchAllSubjects().first;
      final totals = <String, List<double>>{};
      for (final subject in subjects) {
        if (!classes.contains(
            (subject.programType, subject.year, subject.semester))) {
          continue;
        }
        for (final e in await CourseworkRepository().forSubject(subject.id)) {
          if (e.marks.isComplete) {
            final key = _marksKey(e.admissionNumber, subject.programType,
                subject.year, subject.semester);
            totals.putIfAbsent(key, () => []).add(e.marks.total);
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _marks = {
          for (final e in totals.entries)
            e.key: e.value.reduce((a, b) => a + b) / e.value.length,
        };
        _marksLoading = false;
      });
    } on AppFailure catch (e) {
      if (!mounted) return;
      // Left unloaded, so choosing Marks again retries.
      setState(() {
        _marksLoading = false;
        _sort = _Sort.name;
      });
      _tell(e.message);
    }
  }

  void _tell(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// The marked students among those given.
  List<StudentEntry> _chosen(List<StudentEntry> shown) =>
      [for (final e in shown) if (_selected.contains(e.student!.id)) e];
}
