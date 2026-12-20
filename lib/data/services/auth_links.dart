import 'package:firebase_auth/firebase_auth.dart';

/// The page that finishes password emails. Empty means Firebase's default
/// email and handler on the project's own domains. To use a custom handler
/// from `hosting/`, set it to your domain, for example
/// `https://auth.example.org`, finish docs/AUTH_EMAIL_SETUP.md steps 2 and 3,
/// and add the domain under Authentication > Settings > Authorized domains.
const String kAuthLinkBase = '';

/// Settings for a password email. [invite] is a new account choosing its first
/// password; otherwise it is a reset. The handler page reads `kind` from the
/// continue link to say "Set your password" or "Reset your password".
ActionCodeSettings? authActionSettings({
  required bool invite,
  String base = kAuthLinkBase,
}) {
  if (base.isEmpty) return null;
  final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  return ActionCodeSettings(
    url: '$root/done?kind=${invite ? 'invite' : 'reset'}',
    handleCodeInApp: false,
  );
}
