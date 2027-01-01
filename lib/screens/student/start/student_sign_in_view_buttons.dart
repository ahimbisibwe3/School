// ignore_for_file: invalid_use_of_protected_member
part of 'student_sign_in_view.dart';

extension _SignInButtons on _StudentSignInViewState {
  List<Widget> _buttons(BuildContext context, bool isBusy) {
    return [
      ElevatedButton(
        onPressed: isBusy ? null : _submit,
        child: isBusy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : const Text('Sign in'),
      ),
      if (!_guardian) const BiometricSignInButton(door: LoginDoor.student),
      if (!_guardian)
        GoogleSignInButton(
          onPressed: isBusy
              ? null
              : () => _run(
                  (auth) => auth.signInWithGoogle(door: LoginDoor.student),
                ),
        ),
      const SizedBox(height: 8),
      if (!_guardian)
        TextButton(
          onPressed: isBusy
              ? null
              : () {
                  context.read<AuthProvider>().clearError();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StudentActivateView(),
                    ),
                  );
                },
          child: const Text(
            'First time? Activate with your admission code',
            textAlign: TextAlign.center,
          ),
        ),
      // May be the only page: popping gives a black screen.
      TextButton(
        onPressed: isBusy
            ? null
            : () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.roleSelect),
        child: const Text('← Back to role selection'),
      ),
    ];
  }
}
