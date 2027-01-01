// ignore_for_file: invalid_use_of_protected_member
part of 'case_dialog.dart';

extension _CaseDialogStateSave on _CaseDialogState {
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.save(
        DisciplineCase(
          id: _id,
          admissionNumber: widget.admissionNumber,
          date: _date.text,
          offence: _offence.text.trim(),
          action: _action.text.trim(),
          status: _status,
          visible: _visible,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }
}
