// ignore_for_file: invalid_use_of_protected_member
part of 'add_staff_dialog.dart';

extension _AddStaffDialogStateSubmit on _AddStaffDialogState {
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final position = _selected;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final name = _nameController.text.trim();
      final uid = await widget.repository.createStaff(
        name: name,
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        role: position.role,
      );
      if (mounted) Navigator.of(context).pop((uid, name));
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
