import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';
import 'session_clock.dart';
import 'session_policy.dart';
import 'sign_out_steps.dart';

/// Remembers when the phone was last used, so a restart or an hour without
/// use ends the session even though the app was closed in between.
class SessionGuard {
  static const _bootKey = 'session_boot';
  static const _elapsedKey = 'session_elapsed';

  final SessionClock _clock;

  SessionGuard({SessionClock? clock}) : _clock = clock ?? SessionClock();

  Future<SessionStamp?> _saved() async {
    final prefs = await SharedPreferences.getInstance();
    final boot = prefs.getInt(_bootKey);
    final elapsed = prefs.getInt(_elapsedKey);
    return boot == null || elapsed == null ? null : SessionStamp(boot, elapsed);
  }

  /// Records that the phone is in use right now.
  Future<void> stamp() async {
    final now = await _clock.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bootKey, now.boot);
    await prefs.setInt(_elapsedKey, now.elapsedMs);
  }

  Future<bool> expired() async =>
      sessionExpired(last: await _saved(), now: await _clock.now());

  /// At launch, before the first screen: a session that expired while the app
  /// was closed is ended, so no signed-in screen ever shows.
  static Future<void> enforceAtLaunch({SessionGuard? guard}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (!await (guard ?? SessionGuard()).expired()) return;
    await signOutSteps(AuthService(), uid: user.uid);
  }
}
