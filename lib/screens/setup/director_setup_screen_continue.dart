// ignore_for_file: invalid_use_of_protected_member
part of 'director_setup_screen.dart';

extension _DirectorSetupScreenStateContinue on _DirectorSetupScreenState {
  Future<void> _continue() async {
    // Read first: setup completion disposes this screen.
    final setup = context.read<SetupProvider>();
    final auth = context.read<AuthProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });

    final AuthCredential google;
    try {
      final picked = await auth.pickGoogleCredential();
      if (picked == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      google = picked;
      await setup.registerDirector(google);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
      return;
    }

    try {
      await auth.signInWithCredential(google, door: LoginDoor.staff);
    } on AppFailure {
      // Auto sign-in failed; use the Director login.
    }
    await setup.markReady();
  }
}
