import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/biometric_login.dart';
import '../forms/password_reveal.dart';

/// Asks the signed-in person to prove it is really them before a suspension
/// or termination: their password, or the Google chooser when they sign in
/// with Google. The fresh sign-in carries a new `auth_time`, which the
/// database rules require for these actions. False if cancelled or refused
/// (the reason is shown on screen).
///
/// With [allowBiometric], someone who turned on fingerprint or face sign-in is
/// asked for that first; cancelling it falls back to the password.
Future<bool> confirmIdentity(
  BuildContext context, {
  String? action,
  bool allowBiometric = false,
}) async {
  final service = AuthService();
  if (allowBiometric &&
      service.signedInWithPassword &&
      await _confirmByBiometric(service, action)) {
    return true;
  }
  if (!context.mounted) return false;
  final viaPassword = service.signedInWithPassword;
  final password = TextEditingController();
  String? problem;
  bool busy = false;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Confirm it is you'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              viaPassword
                  ? 'Enter your password to ${action ?? 'continue'}.'
                  : 'Choose your Google account to ${action ?? 'continue'}.',
            ),
            if (viaPassword) ...[
              const SizedBox(height: 12),
              PasswordReveal(builder: (obscure, eye) => TextField(
                controller: password,
                obscureText: obscure,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: problem,
                  suffixIcon: eye,
                ),
              )),
            ] else if (problem != null) ...[
              const SizedBox(height: 8),
              Text(problem!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() {
                      busy = true;
                      problem = null;
                    });
                    try {
                      final done =
                          await service.reauthenticate(password: password.text);
                      if (ctx.mounted && done) Navigator.pop(ctx, true);
                      if (!done) setState(() => busy = false);
                    } on AppFailure catch (e) {
                      setState(() {
                        busy = false;
                        problem = e.message;
                      });
                    }
                  },
            child: Text(busy ? 'Checking...' : 'Confirm'),
          ),
        ],
      ),
    ),
  );
  password.dispose();
  return ok == true;
}

/// Checks the fingerprint or face, then signs in again with the login saved for
/// it, so `auth_time` is fresh just as after typing the password. False when it
/// is not set up for this account, is refused, or the saved password is old.
Future<bool> _confirmByBiometric(AuthService service, String? action) async {
  final biometric = BiometricLogin();
  final saved = await biometric.read();
  final email = FirebaseAuth.instance.currentUser?.email;
  if (saved == null || saved.email.toLowerCase() != email?.toLowerCase()) {
    return false;
  }
  if (!await biometric.available()) return false;
  if (!await biometric.verify('Confirm to ${action ?? 'continue'}')) {
    return false;
  }
  try {
    return await service.reauthenticate(password: saved.password);
  } on AppFailure {
    return false;
  }
}
