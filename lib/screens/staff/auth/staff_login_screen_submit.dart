// ignore_for_file: invalid_use_of_protected_member
part of 'staff_login_screen.dart';

extension _StaffLoginScreenStateSubmit on _StaffLoginScreenState {
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await context.read<AuthProvider>().signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            door: LoginDoor.staff,
          );
      // The router navigates; errors show via lastError.
    } on AppFailure catch (_) {
      // Already in lastError; catch only to avoid an unhandled error.
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitGoogle() async {
    setState(() => _isSubmitting = true);
    try {
      await context.read<AuthProvider>().signInWithGoogle(
            door: LoginDoor.staff,
          );
    } on AppFailure catch (_) {
      // Already in lastError.
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (!email.contains('@')) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter your email above first.')),
      );
      return;
    }
    try {
      await context.read<AuthProvider>().sendPasswordReset(email);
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
