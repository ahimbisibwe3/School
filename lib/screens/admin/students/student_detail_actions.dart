// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'student_detail_screen.dart';

extension _StudentDetailActions on _StudentDetailScreenState {
  StudentRecord get _student => widget.student;

  num? get _currentSet => _setEdited ? _editedSet : _student.setNumber;

  String? get _currentHtin => _setEdited ? _editedHtin : _student.htin;

  /// The Registrar or secretary types the set and the HTIN.
  Future<void> _editSetAndHtin() async {
    final codes = UhpabCodesRepository();
    String? prefix;
    try {
      prefix = htinPrefix(
        intakeLabel: _student.intake,
        schoolCode: await codes.schoolCode(),
        programmeCode: (await codes.programmeCodes())[_student.programType],
      );
    } catch (_) {
      // Offline or not allowed to read: the dialog just has no suggestion.
    }
    if (!mounted) return;
    final typed = await askSetAndHtin(
      context,
      setNumber: _currentSet,
      htin: _currentHtin,
      htinPrefix: prefix,
      askProgrammeCode: context.read<AuthProvider>().resolvedRole ==
          UserRole.registrar,
    );
    if (typed == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (typed.programmeCode != null) {
        await codes.saveProgrammeCode(_student.programType, typed.programmeCode!);
      }
      await StudentRepository().updateSetAndHtin(
        studentId: _student.id,
        setNumber: typed.setNumber,
        htin: typed.htin,
      );
      setState(() {
        _setEdited = true;
        _editedSet = typed.setNumber;
        _editedHtin = typed.htin.isEmpty ? null : typed.htin;
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  String get _bioKey => AdmissionNumber.bioKey(_student.admissionNumber);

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
      extra: (bioKey: _bioKey, label: '${_student.name} · ${_student.admissionNumber}'),
    );
    if (mounted) setState(() => _bio = _loadBio());
  }

  Future<List<Map<String, dynamic>>> _loadDocuments() async {
    final api = StudentAccountApi();
    try {
      return await api.studentDocuments(_student.id);
    } finally {
      api.close();
    }
  }

  Future<void> _uploadDocument() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StaffNoticeScreen(presetStudentId: _student.id),
      ),
    );
    if (mounted) setState(() => _documents = _loadDocuments());
  }

  Future<void> _openDocument(Map<String, dynamic> doc) async {
    final api = StudentAccountApi();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await api.sentDocumentFile('${doc['id']}');
      if (!mounted) return;
      await openToPrint(context, '${doc['fileName']}', bytes);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the file.')),
      );
    } finally {
      api.close();
    }
  }

  /// "Student", "Class" or "Set" from the audience key a file was sent to.
  String _audienceLabel(String key) => key.startsWith('s_')
      ? 'Student'
      : key.contains('_set_')
          ? 'Set'
          : key.contains('_y_')
              ? 'Class'
              : 'All';

  /// Statuses the Registrar sets by hand. Retake and pushed back come from
  /// publishing results, completing the course too, and graduating is offered
  /// only once the course is completed (and then checked).
  List<StudentStatus> get _manualStatuses => [
        for (final status in StudentStatus.values)
          if (status != _student.status &&
              status != StudentStatus.retake &&
              status != StudentStatus.pushedBack &&
              status != StudentStatus.completedCourse &&
              (status != StudentStatus.graduated ||
                  _student.status == StudentStatus.completedCourse))
            status,
      ];

  Widget _actionsMenu(BuildContext context) {
    final canSetStatus = StaffAccess.of(context).canSetStudentStatus;
    if (!_canManageAccount && !canSetStatus) return const SizedBox.shrink();
    return PopupMenuButton<Object>(
      tooltip: 'More',
      onSelected: (choice) async {
        if (choice == 'account') {
          _openAccountSheet();
        } else if (choice is StudentStatus) {
          final changed = await changeStudentStatus(context, _student, choice);
          if (changed && mounted) Navigator.of(context).pop();
        }
      },
      itemBuilder: (_) => [
        if (_canManageAccount)
          const PopupMenuItem(value: 'account', child: Text('Student account')),
        if (canSetStatus)
          for (final status in _manualStatuses)
            PopupMenuItem(value: status, child: Text(status.action)),
      ],
    );
  }
}
