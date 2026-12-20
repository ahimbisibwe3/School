// ignore_for_file: invalid_use_of_protected_member
part of 'invite_dialog.dart';

extension _InviteDialogStateSend on _InviteDialogState {
  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final email = _email.text.trim().toLowerCase();
    try {
      await widget.repository.createStaff(
        name: _name.text.trim(),
        email: email,
        phone: _phone.text.trim(),
        role: _role,
        asLeadingDirector: true,
      );
      if (mounted) Navigator.pop(context, email);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _sending = false;
        });
      }
    }
  }
}
