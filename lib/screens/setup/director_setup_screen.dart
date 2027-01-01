import 'package:firebase_auth/firebase_auth.dart' show AuthCredential;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/setup_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/forms/app_text_field.dart';

part 'director_setup_screen_create.dart';
part 'director_setup_screen_continue.dart';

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
