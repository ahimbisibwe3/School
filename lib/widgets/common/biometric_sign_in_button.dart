import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/biometric_login.dart';
import '../../data/services/saved_login.dart';
import '../../providers/auth_provider.dart';

/// "Sign in with fingerprint or face", shown only where this phone has a
/// login saved for this [door] (switched on in Settings after signing in).
class BiometricSignInButton extends StatefulWidget {
  final LoginDoor door;

  const BiometricSignInButton({super.key, required this.door});

  @override
  State<BiometricSignInButton> createState() => _BiometricSignInButtonState();
}

class _BiometricSignInButtonState extends State<BiometricSignInButton> {
  final _biometric = BiometricLogin();
  SavedLogin? _saved;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await _biometric.read();
    if (!mounted) return;
    if (saved != null && saved.door == widget.door.name) {
      setState(() => _saved = saved);
    }
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _signIn() async {
    final saved = _saved;
    if (saved == null || _busy) return;
    setState(() => _busy = true);
    try {
      final ok = await _biometric.verify('Sign in to your account');
      if (!ok || !mounted) return;
      await context.read<AuthProvider>().signIn(
            email: saved.email,
            password: saved.password,
            door: widget.door,
          );
    } on InvalidCredentialsFailure {
      // The password was changed since: the saved login is of no use now.
      await _biometric.clear();
      if (mounted) {
        context.read<AuthProvider>().clearError();
        setState(() => _saved = null);
      }
      _say('Your password has changed. Sign in with your password, then '
          'switch fingerprint sign-in on again in Settings.');
    } on AppFailure catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_saved == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        onPressed: _busy ? null : _signIn,
        icon: const Icon(Icons.fingerprint),
        label: const Text('Sign in with fingerprint or face'),
      ),
    );
  }
}
