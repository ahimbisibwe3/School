// ignore_for_file: invalid_use_of_protected_member
part of 'student_sign_in_view.dart';

extension _StudentSignInViewStateRun on _StudentSignInViewState {
  Future<void> _run(Future<void> Function(AuthProvider auth) action) async {
    setState(() => _busy = true);
    try {
      await action(context.read<AuthProvider>());
    } on AppFailure catch (_) {
      // Already in lastError.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The email to sign in with: an email as typed, or the one the school
  /// holds for a username or admission number.
  Future<String?> _signInEmail(String identifier) async {
    if (identifier.contains('@')) return identifier;
    final api = StudentAccountApi();
    try {
      return await api.resolveLogin(identifier);
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return null;
    } finally {
      api.close();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final identifier = _identifier.text.trim();
    final password = _password.text;
    if (_guardian) return _submitGuardian(identifier, password);
    await _run((auth) async {
      final email = await _signInEmail(identifier);
      if (email == null) return;
      await auth.signIn(
        email: email,
        password: password,
        door: LoginDoor.student,
      );
    });
  }

  /// A parent or guardian: the Worker checks number, names and the student's
  /// password, and gives a read-only session.
  Future<void> _submitGuardian(String number, String password) async {
    await _run((auth) async {
      final api = StudentAccountApi();
      final String token;
      try {
        token = await api.guardianSession(
          admissionNumber: number,
          fullNames: _names.text.trim(),
          password: password,
        );
      } on AppFailure catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
        return;
      } finally {
        api.close();
      }
      await auth.signInGuardian(token);
    });
  }

  Future<void> _forgotPassword() async {
    final identifier = _identifier.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (!identifier.contains('@')) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Forgot your password? Visit the Registrar to have your account '
            'reset. If you signed up with an email, enter it above.',
          ),
        ),
      );
      return;
    }
    try {
      await context.read<AuthProvider>().sendPasswordReset(identifier);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'If an account exists for that email, a reset link is on its way.',
          ),
        ),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
