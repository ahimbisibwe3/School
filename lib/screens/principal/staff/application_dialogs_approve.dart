// ignore_for_file: invalid_use_of_protected_member
part of 'application_dialogs.dart';

extension _ApproveApplicationDialogStateApprove on _ApproveApplicationDialogState {
  Future<void> _approve() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.approve(
        application: widget.application,
        position: _title.text,
        roles: _roles.toList(),
        addToList: _addToList,
      );
      if (_addToList) {
        try {
          await StaffPositionRepository().addPosition(_title.text);
        } catch (_) {
          // Already listed, or not allowed: the approval stands.
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }
}
