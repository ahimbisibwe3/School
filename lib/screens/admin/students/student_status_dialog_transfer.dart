// ignore_for_file: invalid_use_of_protected_member
part of 'student_status_dialog.dart';

extension _StatusDetailsDialogStateTransfer on _StatusDetailsDialogState {
  bool get _transfer => widget.status == StudentStatus.transferredOut;

  void _save() {
    if (_transfer) {
      final error = StatusDetails.checkLetter(_first.text);
      if (error != null) {
        setState(() => _firstError = error);
        return;
      }
      Navigator.of(context)
          .pop(StatusDetails(transferLetter: _first.text.trim()));
      return;
    }
    final reasonError = StatusDetails.checkReason(_first.text);
    final countError = StatusDetails.checkSemesters(_second.text);
    if (reasonError != null || countError != null) {
      setState(() {
        _firstError = reasonError;
        _secondError = countError;
      });
      return;
    }
    Navigator.of(context).pop(StatusDetails(
      leaveReason: _first.text.trim(),
      leaveSemesters: int.parse(_second.text.trim()),
    ));
  }
}
