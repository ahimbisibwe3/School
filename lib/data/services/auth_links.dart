import 'package:firebase_auth/firebase_auth.dart';

/// The page that finishes password emails: the custom handler in `hosting/`,
/// served from the school's own domain, for example
/// `https://auth.editpro.site`. Leave empty to fall back to Firebase's email;
/// do not set it until docs/AUTH_EMAIL_SETUP.md steps 2 and 3 are done.
/// The domain must also be under Authentication > Settings > Authorized domains.
const String kAuthLinkBase = 'https://auth.editpro.site';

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
