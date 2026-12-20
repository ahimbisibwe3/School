part of 'device_access_tiles.dart';

extension DeviceAccessTilesChangeCode on DeviceAccessTiles {
  Future<void> _changeCode(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final api = DeviceAccessApi();
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Change access code?'),
          content: const Text(
            'Your old code stops working at once. You will get a new one to save.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      if (!await _signInAgain(context)) return;
      await api.refreshSignIn();
      final code = await api.createCode();
      if (!context.mounted) return;
      await DeviceAccessFlow.showCodeDialog(context, code);
      await api.confirmCode();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(DeviceAccessFlow.messageFor(e))));
    } finally {
      api.close();
    }
  }

  /// Asks for the password again, or shows the Google chooser for Google
  /// accounts. False if cancelled.
  Future<bool> _signInAgain(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final viaGoogle = user.providerData.any((p) => p.providerId == 'google.com') &&
        !user.providerData.any((p) => p.providerId == 'password');
    AuthCredential? credential;
    if (viaGoogle) {
      credential = await AuthService().pickGoogleCredential();
    } else {
      final password = await _askPassword(context);
      if (password == null || user.email == null) return false;
      credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
    }
    if (credential == null) return false;
    try {
      await user.reauthenticateWithCredential(credential);
      return true;
    } on FirebaseAuthException {
      throw const DeviceAccessFailure(
        'That password or account was not accepted.',
        401,
      );
    }
  }
}
