import 'package:firebase_auth/firebase_auth.dart' show AuthCredential;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/setup_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/forms/app_text_field.dart';

/// One-time first-run setup: the first Google account becomes the Leading
/// Director, by email and password (confirmed by an emailed link) or Google.
/// The only screen until done.
class DirectorSetupScreen extends StatefulWidget {
  const DirectorSetupScreen({super.key});

  @override
  State<DirectorSetupScreen> createState() => _DirectorSetupScreenState();
}

class _DirectorSetupScreenState extends State<DirectorSetupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _emailSent = false;
  String? _notice;
  AppFailure? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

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
            if (_emailSent) ...[
              Text(
                'We sent a link to ${_email.text.trim()}. Open it, enter the '
                'same password you just chose, and your email is confirmed. '
                'Then come back here.',
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _confirmed,
                child: Text(_busy ? 'Please wait...' : "I've confirmed my email"),
              ),
              TextButton(
                onPressed: _busy ? null : _resend,
                child: const Text('Send the link again'),
              ),
              if (_notice != null) Text(_notice!),
            ] else ...[
              AppTextField(controller: _name, label: 'Full name'),
              AppTextField(
                controller: _email,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
              ),
              AppTextField(
                controller: _password,
                label: 'Password',
                obscureText: true,
              ),
              AppTextField(
                controller: _confirm,
                label: 'Confirm password',
                obscureText: true,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _busy ? null : _create,
                child: Text(_busy ? 'Please wait...' : 'Create account'),
              ),
              if (AuthService.googleSupported) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _continue,
                  icon: const Icon(Icons.account_circle_outlined),
                  label: const Text('Continue with Google'),
                ),
              ],
            ],
            if (_error != null) AppInlineError(failure: _error!),
          ],
        ),
      ),
    );
  }
}
