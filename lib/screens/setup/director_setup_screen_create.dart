// ignore_for_file: invalid_use_of_protected_member
part of 'director_setup_screen.dart';

extension _DirectorSetupScreenStateCreate on _DirectorSetupScreenState {
  Future<void> _create() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    String? problem;
    if (name.length < 2) {
      problem = 'Enter your full name.';
    } else if (!email.contains('@') || !email.contains('.')) {
      problem = 'Enter a valid email address.';
    } else if (_password.text.length < 8) {
      problem = 'The password must be at least 8 characters.';
    } else if (_password.text != _confirm.text) {
      problem = 'The two passwords do not match.';
    }
    if (problem != null) {
      setState(() => _error = StaffManagementFailure(problem!));
      return;
    }
    final setup = context.read<SetupProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await setup.registerDirectorWithEmail(
        name: name,
        email: email,
        password: _password.text,
      );
      if (mounted) setState(() => _emailSent = true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() async {
    final setup = context.read<SetupProvider>();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await setup.resendDirectorVerification();
      if (mounted) setState(() => _notice = 'Link sent again.');
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _confirmed() async {
    final setup = context.read<SetupProvider>();
    final auth = context.read<AuthProvider>();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    final ok = await setup.isDirectorEmailConfirmed();
    if (!ok) {
      if (mounted) {
        setState(() {
          _notice = 'Not confirmed yet. Open the link in your email first.';
          _busy = false;
        });
      }
      return;
    }
    try {
      await auth.signIn(
        email: _email.text.trim(),
        password: _password.text,
        door: LoginDoor.staff,
      );
    } on AppFailure {
      // Auto sign-in failed; use the Director login.
    }
    await setup.markReady();
  }
}
