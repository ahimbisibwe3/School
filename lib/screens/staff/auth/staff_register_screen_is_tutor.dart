// ignore_for_file: invalid_use_of_protected_member
part of 'staff_register_screen.dart';

extension _StaffRegisterScreenStateIsTutor on _StaffRegisterScreenState {
  /// Tutor picked from the list, or "tutor" typed under Other.
  bool get _isTutor =>
      _selected == tutorPosition || (_isOther && isTutorTitle(_title.text));

  /// Signed in with Google already: no email or password to type.
  bool get _google => context.read<AuthProvider>().needsRegistration;

  Future<void> _cancelGoogle() async {
    await context.read<AuthProvider>().signOut();
    if (mounted) context.go(AppRoutes.welcome);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_google && _password.text != _confirm.text) {
      setState(() => _error = const UnknownFailure('Passwords do not match.'));
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      if (_google) {
        await auth.completeGoogleRegistration(
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          position: _isOther ? _title.text.trim() : _selected!,
          description: _isOther ? _description.text.trim() : '',
          isOther: _isOther,
          asTutor: _isTutor,
        );
      } else if (_isTutor) {
        // A tutor keeps a record of their own (subjects, files) behind the
        // same form.
        await auth.registerTutor(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
        );
      } else {
        await auth.registerApplicant(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
          position: _isOther ? _title.text.trim() : _selected!,
          description: _isOther ? _description.text.trim() : '',
          isOther: _isOther,
        );
      }
      // The router moves to the waiting screen.
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _required(String? v, [int min = 2]) =>
      (v == null || v.trim().length < min) ? 'Required' : null;
}
