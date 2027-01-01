import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/auth_service.dart';
import '../forms/password_reveal.dart';

/// Asks the signed-in person to prove it is really them before a suspension
/// or termination: their password, or the Google chooser when they sign in
/// with Google. The fresh sign-in carries a new `auth_time`, which the
/// database rules require for these actions. False if cancelled or refused
/// (the reason is shown on screen).
Future<bool> confirmIdentity(BuildContext context, {String? action}) async {
  final service = AuthService();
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
