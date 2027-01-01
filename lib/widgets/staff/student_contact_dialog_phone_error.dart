// ignore_for_file: invalid_use_of_protected_member
part of 'student_contact_dialog.dart';

extension _StudentContactDialogStatePhoneError on _StudentContactDialogState {
  String? _phoneError(String? v) =>
      (v ?? '').trim().length > 30 ? 'At most 30 characters' : null;

  String? _emailError(String? v) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return null;
    if (text.length > 120) return 'At most 120 characters';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)
        ? null
        : 'Enter a valid email address';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.repository.save(
        widget.sharedKey,
        StudentContact(
          phone: _phone.text,
          email: _email.text,
          guardianPhone: _parentPhone.text,
          guardianName: _parentName.text,
        ),
        office: widget.office,
      );
      if (mounted) Navigator.of(context).pop();
    } on SentForApproval catch (e) {
      // Queued, not an error: close, so it cannot be sent twice.
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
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
