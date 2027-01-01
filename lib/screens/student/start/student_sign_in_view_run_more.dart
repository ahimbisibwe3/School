part of 'student_sign_in_view.dart';

extension _StudentSignInViewStateRunMore on _StudentSignInViewState {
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
