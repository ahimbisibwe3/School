import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/errors/app_failure.dart';
import '../../data/repositories/registration_repository.dart';
import '../../data/services/device_access_api.dart';
import '../../providers/auth_provider.dart';

part 'device_access_flow_gate.dart';
part 'device_access_flow_remember.dart';
part 'device_access_flow_codes.dart';

/// Whether a sign-in on this phone needs the access code first.
enum DeviceGate {
  /// A phone this person already uses, or registration is open.
  none,

  /// A new phone and registration is closed: the code is required.
  askCode,

  /// Registration could not be read; try again at the next opening.
  tryLater,
}

/// What staff, directors and tutors see after signing in: their personal access
/// code (until they confirm saving it) and the "Remember this device?" question.
class DeviceAccessFlow {
  DeviceAccessFlow._();

  static String? _doneFor;
  static bool _running = false;

  /// A phone this person already uses never asks for the code. A new phone asks
  /// only once registration is closed.
  static DeviceGate decideGate({
    required bool deviceKnown,
    required bool? registrationOpen,
  }) {
    if (deviceKnown) return DeviceGate.none;
    if (registrationOpen == null) return DeviceGate.tryLater;
    return registrationOpen ? DeviceGate.none : DeviceGate.askCode;
  }

  static String _rememberKey(String uid) => 'device_remember_$uid';

  /// Runs once per sign-in, a moment after the home screen first shows. Any
  /// failure (offline, server down) is skipped quietly and tried again the
  /// next time a home screen opens.
  static void runOnce(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || _doneFor == uid || _running || !context.mounted) return;
      _running = true;
      final api = DeviceAccessApi();
      try {
        if (!await _passGate(context, api, uid)) return;
        if (!context.mounted) return;
        await _ensureCode(context, api);
        if (!context.mounted) return;
        await _ensureDevice(context, api, uid);
        _doneFor = uid;
      } catch (_) {
        // Try again at the next opening.
      } finally {
        _running = false;
        api.close();
      }
    });
  }

  /// Asks "Remember this device?". Returns true for yes.
  static Future<bool> askRemember(BuildContext context) =>
      _askRemember(context);

  /// Registers this device. If the school has closed registration the access
  /// code is asked for; using it gives a new code, which is shown and saved.
  /// Returns true when the device is remembered.
  static Future<bool> rememberThisDevice(
    BuildContext context,
    DeviceAccessApi api,
  ) =>
      _rememberThisDevice(context, api);

  /// Shows a code once and does not close until the person says they saved it.
  static Future<void> showCodeDialog(
    BuildContext context,
    String code, {
    bool afterUse = false,
  }) =>
      _showCodeDialog(context, code, afterUse: afterUse);

  /// "ABCD EFGH JKLM": easier to read and to copy down.
  static String grouped(String code) => [
        for (var i = 0; i < code.length; i += 4)
          code.substring(i, i + 4 > code.length ? code.length : i + 4),
      ].join(' ');

  /// Asks for the access code. Null if cancelled.
  static Future<String?> askForCode(BuildContext context, {String? error}) =>
      _askForCode(context, error: error);

  /// A message for the person; failures here are always plain sentences.
  static String messageFor(Object error) =>
      error is AppFailure ? error.message : 'Something went wrong. Please try again.';
}
