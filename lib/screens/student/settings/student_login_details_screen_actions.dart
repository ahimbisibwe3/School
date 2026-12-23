// ignore_for_file: invalid_use_of_protected_member
part of 'student_login_details_screen.dart';

extension _LoginDetailsActions on _StudentLoginDetailsScreenState {
  Future<void> _load() async {
    try {
      final d = await _api.loginDetails();
      if (mounted) setState(() => _details = d);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _change(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addEmail() async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Another sign-in email'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty) return;
    await _change(() => _api.addEmail(email));
  }

  Future<void> _removeEmail() => _change(_api.removeEmail);

  /// A plain page of the details. No password and no activation code.
  Future<void> _savePdf() async {
    final student = context.read<StudentProvider>().currentStudent;
    final d = _details;
    if (student == null || d == null) return;
    String show(String v) => v.isEmpty ? 'None' : v;
    final bytes = slipPdf([
      const SlipLine(
        'CONFIGSCH student login details',
        size: 16,
        bold: true,
        gap: 28,
      ),
      SlipLine('Name: ${student.name}'),
      SlipLine('Admission number: ${student.admissionNumber}'),
      SlipLine('Username: ${show(d.username)}'),
      SlipLine('Email on file with the Registrar: ${show(d.registrarEmail)}'),
      SlipLine('Another sign-in email: ${show(d.aliasEmail)}'),
      SlipLine('Phone on file: ${show(d.phone)}'),
      const SlipLine.space(),
      const SlipLine(
        'Sign in with your admission number, username or email, and your '
        'password. Keep your password private.',
      ),
    ]);
    await saveToPhone(
      context,
      'login-details-${student.admissionNumber.replaceAll('/', '-')}.pdf',
      bytes,
    );
  }
}
