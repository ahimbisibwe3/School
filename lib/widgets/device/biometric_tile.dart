import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/services/biometric_login.dart';
import '../../data/services/saved_login.dart';
import '../../providers/auth_provider.dart';
import '../forms/password_reveal.dart';

/// Settings switch for signing in by fingerprint or face. Turning it on asks
/// for the password once, then for the fingerprint or face, which proves it
/// works on this phone. The login stays on this phone only.
class BiometricTile extends StatefulWidget {
  const BiometricTile({super.key});

  @override
  State<BiometricTile> createState() => _BiometricTileState();
}

class _BiometricTileState extends State<BiometricTile> {
  final _biometric = BiometricLogin();
  bool _loaded = false;
  bool _supported = false;
  bool _enabled = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final supported = await _biometric.available();
    final saved = await _biometric.read();
    if (!mounted) return;
    setState(() {
      _supported = supported;
      _enabled = saved != null;
      _loaded = true;
    });
  }

  /// A verified account that signs in with an email and password.
  User? get _eligibleUser {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified || user.email == null) return null;
    final hasPassword = user.providerData.any((p) => p.providerId == 'password');
    return hasPassword ? user : null;
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<String?> _askPassword() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter your password'),
        content: PasswordReveal(
          builder: (obscure, eye) => TextField(
            controller: controller,
            obscureText: obscure,
            autofocus: true,
            decoration: InputDecoration(labelText: 'Password', suffixIcon: eye),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Continue'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _turnOn() async {
    final user = _eligibleUser;
    if (user == null) return;
    final door = context.read<AuthProvider>().isStudentAccount
        ? LoginDoor.student
        : LoginDoor.staff;
    final password = await _askPassword();
    if (password == null || password.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
      // The fingerprint or face used here is the one that will sign in.
      final ok = await _biometric.verify(
        'Confirm your fingerprint or face to turn this on',
      );
      if (!ok) {
        _say('Fingerprint or face was not confirmed, so it stays off.');
        return;
      }
      await _biometric.save(SavedLogin(
        email: user.email!,
        password: password,
        door: door.name,
      ));
      if (mounted) setState(() => _enabled = true);
      _say('Fingerprint or face sign-in is on for this phone.');
    } on FirebaseAuthException {
      _say('That password is not right.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _turnOff() async {
    await _biometric.clear();
    if (mounted) setState(() => _enabled = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final canUse = _supported && _eligibleUser != null;
    return SwitchListTile(
      secondary: const Icon(Icons.fingerprint),
      title: const Text('Sign in with fingerprint or face'),
      subtitle: Text(
        !_supported
            ? 'Set up a fingerprint or face unlock on this phone first.'
            : _eligibleUser == null
                ? 'Needs a verified email-and-password account.'
                : 'Sign in without typing. Kept on this phone only.',
      ),
      value: _enabled,
      onChanged: _busy || (!canUse && !_enabled)
          ? null
          : (on) => on ? _turnOn() : _turnOff(),
    );
  }
}
