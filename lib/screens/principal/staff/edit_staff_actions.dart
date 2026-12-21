// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'edit_staff_dialog.dart';

extension _EditStaffActions on _EditStaffDialogState {
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    if (name == widget.staff.name.trim()) {
      Navigator.of(context).pop(false);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.repository.updateDetails(
        staffId: widget.staff.id,
        name: name,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
