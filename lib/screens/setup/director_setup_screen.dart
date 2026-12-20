import 'package:firebase_auth/firebase_auth.dart' show AuthCredential;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/setup_provider.dart';
import '../../widgets/common/app_error_display.dart';

/// One-time first-run setup: the first Google account becomes the Leading
/// Director. The only screen until done.
class DirectorSetupScreen extends StatefulWidget {
  const DirectorSetupScreen({super.key});

  @override
  State<DirectorSetupScreen> createState() => _DirectorSetupScreenState();
}

class _DirectorSetupScreenState extends State<DirectorSetupScreen> {
  bool _busy = false;
  AppFailure? _error;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('School Setup'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Register as Leading Director',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'The first person to continue becomes the Leading Director. '
              'This can only be done once.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            if (!AuthService.googleSupported)
              const Text(
                'Set up the school on an Android phone or iPhone. Google '
                'sign-in is unavailable here.',
              )
            else
              ElevatedButton.icon(
                onPressed: _busy ? null : _continue,
                icon: const Icon(Icons.account_circle_outlined),
                label: Text(_busy ? 'Please wait...' : 'Continue with Google'),
              ),
            if (_error != null) AppInlineError(failure: _error!),
          ],
        ),
      ),
    );
  }
}
