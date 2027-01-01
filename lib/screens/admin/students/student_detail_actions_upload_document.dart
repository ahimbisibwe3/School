// ignore_for_file: invalid_use_of_protected_member
part of 'student_detail_screen.dart';

extension _StudentDetailActionsUploadDocument on _StudentDetailScreenState {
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
              // Sending home has its own form and keeps the student Active.
              status != StudentStatus.suspended &&
              status != StudentStatus.retake &&
              status != StudentStatus.pushedBack &&
              status != StudentStatus.completedCourse &&
              (status != StudentStatus.graduated ||
                  _student.status == StudentStatus.completedCourse))
            status,
      ];

  /// Sends the student home with the terms typed, or ends it.
  Future<void> _suspend() async {
    final messenger = ScaffoldMessenger.of(context);
    final terms = await askSuspension(context, _student);
    if (terms == null || !mounted) return;
    try {
      await StudentRepository().suspendStudent(
        student: _student,
        suspension: terms,
      );
      messenger.showSnackBar(
        SnackBar(content: Text('${_student.name} is sent home.')),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _endSuspension() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await StudentRepository().endSuspension(student: _student);
      messenger.showSnackBar(
        const SnackBar(content: Text('The suspension has ended.')),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}
