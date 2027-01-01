// ignore_for_file: invalid_use_of_protected_member
part of 'report_dialog.dart';

extension _ReportDialogStateRun on _ReportDialogState {
  Future<void> _run(Future<void> Function() task) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
    } on AppFailure catch (e) {
      _error = e;
    } catch (_) {
      _error = const UnknownFailure('Something went wrong. Try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _find() => _run(() async {
        final problem = AdmissionNumber.basicError(_number.text);
        if (problem != null) throw UnknownFailure(problem);
        // Asked of the Worker: verified staff may report a case but may not
        // read the students collection.
        final api = StudentAccountApi();
        try {
          _student = await api.disciplineStudent(_number.text.trim());
        } on StudentAccountFailure catch (e) {
          if (e.status == 404) {
            throw const UnknownFailure('No student has this number.');
          }
          rethrow;
        } finally {
          api.close();
        }
      });

  Future<void> _send() async {
    final student = _student;
    if (student == null || !_form.currentState!.validate()) return;
    await _run(() async {
      final id = await widget.repository.submit(
        admissionNumber: student.admissionNumber,
        studentName: student.name,
        date: _date.text,
        offence: _offence.text.trim(),
        action: _action.text.trim(),
        name: widget.name,
        role: widget.role,
      );
      // Best effort: the report is saved whether or not the alert goes out.
      unawaited(announceApproval('discipline_report', id));
      if (mounted) Navigator.pop(context, true);
    });
  }
}
