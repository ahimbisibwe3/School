import 'dart:io' show Platform;
import 'dart:math';

import 'package:android_id/android_id.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Who this device is, for the staff device list and access codes.
///
/// Android: the system's ANDROID_ID, which normally survives a reinstall with
/// the same signing key. Everywhere else (and if Android gives nothing): a
/// random ID kept in app storage, so clearing the app's data means entering
/// the access code again. The Worker stores only a keyed hash of it.
class DeviceIdentity {
  DeviceIdentity._();

  static const _prefsKey = 'device_access_id';
  static String? _cached;

  static Future<String> id() async {
    final cached = _cached;
    if (cached != null) return cached;

    String? value;
    if (!kIsWeb && Platform.isAndroid) {
      try {
        value = await const AndroidId().getId();
      } catch (_) {
        value = null;
      }
    }
    if (value == null || value.length < 8) {
      final prefs = await SharedPreferences.getInstance();
      value = prefs.getString(_prefsKey);
      if (value == null || value.length < 8) {
        final random = Random.secure();
        value = List.generate(
          32,
          (_) => random.nextInt(16).toRadixString(16),
        ).join();
        await prefs.setString(_prefsKey, value);
      }
    }
    return _cached = value;
  }

  /// One of the platform names the Worker accepts.
  static String platform() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    return 'web';
  }

  /// A plain name for the device list.
  static String label() => switch (platform()) {
        'android' => 'Android phone or tablet',
        'ios' => 'iPhone or iPad',
        'windows' => 'Windows computer',
        'macos' => 'Mac',
        _ => 'Web browser',
      };
}
