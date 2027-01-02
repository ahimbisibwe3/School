import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Puts a reminder in the phone's own Clock or Calendar app (Android).
class PhoneReminder {
  static const _channel = MethodChannel('school/reminder');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// A Clock alarm has a time of day but no date, so it suits only the next
  /// 24 hours.
  static bool canAlarm(DateTime at) =>
      at.difference(DateTime.now()) < const Duration(hours: 24);

  /// False when the phone has no app that can take it.
  static Future<bool> add(String title, DateTime at,
      {required bool calendar}) async {
    try {
      return await _channel.invokeMethod<bool>(
            calendar ? 'calendar' : 'alarm',
            {'title': title, 'at': at.millisecondsSinceEpoch},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
