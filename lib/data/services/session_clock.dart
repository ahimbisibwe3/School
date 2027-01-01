import 'package:flutter/services.dart';

import 'session_policy.dart';

/// Reads the phone's boot count and elapsed time from Android (MainActivity).
/// Elsewhere the wall clock stands in, so a clock set backwards also signs
/// the person out.
class SessionClock {
  static const _channel = MethodChannel('school/session');

  Future<SessionStamp> now() async {
    try {
      final data = await _channel.invokeMapMethod<String, Object?>('clock');
      final boot = data?['boot'];
      final elapsed = data?['elapsed'];
      if (boot is int && elapsed is int) return SessionStamp(boot, elapsed);
    } on PlatformException {
      // Fall through to the wall clock.
    } on MissingPluginException {
      // Not Android.
    }
    return SessionStamp(-1, DateTime.now().millisecondsSinceEpoch);
  }
}
