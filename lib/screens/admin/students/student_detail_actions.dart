// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'student_detail_screen.dart';

extension _StudentDetailActions on _StudentDetailScreenState {
  StudentRecord get _student => widget.student;

  num? get _currentSet => _setEdited ? _editedSet : _student.setNumber;

  String? get _currentNsin => _setEdited ? _editedNsin : _student.uhpabNsin;

  /// The Registrar or secretary types the set and the UHPAB NSIN.
  Future<void> _editSetAndNsin() async {
    final typed = await askSetAndNsin(
      context,
      setNumber: _currentSet,
      uhpabNsin: _currentNsin,
    );
    if (typed == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await StudentRepository().updateSetAndNsin(
        studentId: _student.id,
        setNumber: typed.setNumber,
        uhpabNsin: typed.uhpabNsin,
      );
      setState(() {
        _setEdited = true;
        _editedSet = typed.setNumber;
        _editedNsin = typed.uhpabNsin.isEmpty ? null : typed.uhpabNsin;
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  String get _bioKey => StudentNumber.bioKey(_student.studentNumber);

  Future<Map<String, String>> _loadBio() =>
      StudentBioRepository().load(_bioKey);

  /// Timetables that apply to the student's class, drafts included.
  Future<List<Timetable>> _loadTimetables() async {
    final all = await TimetableRepository().fetchAll();
    return [
      for (final t in all)
        if ((t.programType.isEmpty ||
                t.programType == _student.programType.name) &&
            (t.year == 0 || t.year == _student.year) &&
            (t.semester == 0 || t.semester == _student.semester))
          t,
    ];
  }

  Future<void> _editBio() async {
    await context.push(
      AppRoutes.registrarStudentBio,
      extra: (bioKey: _bioKey, label: '${_student.name} · ${_student.studentNumber}'),
    );
    if (mounted) setState(() => _bio = _loadBio());
  }
}
