// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateLoadMarks on _BulkStudentsScreenState {
  /// Performance is the average of a student's coursework totals over the
  /// units of the class; loaded the first time it is asked for.
  Future<void> _loadMarks() async {
    final g = widget.group;
    if (g == null || _marks != null || _marksLoading) return;
    setState(() => _marksLoading = true);
    try {
      final subjects = await StructureRepository().watchAllSubjects().first;
      final totals = <String, List<double>>{};
      for (final subject in subjects) {
        if (subject.programType != g.programType ||
            subject.year != g.year ||
            subject.semester != g.semester) {
          continue;
        }
        for (final e in await CourseworkRepository().forSubject(subject.id)) {
          if (e.marks.isComplete) {
            totals.putIfAbsent(e.admissionNumber, () => []).add(e.marks.total);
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
      setState(() {
        _marks = const {};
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

  /// The marked students that are still on the screen.
  List<StudentEntry> _chosen(List<StudentEntry> shown) =>
      [for (final e in shown) if (_selected.contains(e.student!.id)) e];
}
