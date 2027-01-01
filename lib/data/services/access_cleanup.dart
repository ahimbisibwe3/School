import 'device_access_api.dart';

/// Takes the access code and devices away from an account that was just
/// suspended or terminated. Best effort: the Worker also does this every day,
/// and a suspended account cannot use its code or devices meanwhile, so a
/// failure here (offline, not configured) is never shown.
class AccessCleanup {
  AccessCleanup._();

  static Future<void> cancel(String uid) async {
    final api = DeviceAccessApi();
    try {
      await api.cancelAccessFor(uid);
    } catch (_) {
      // The daily cleanup catches it.
    } finally {
      api.close();
    }
  }
}
