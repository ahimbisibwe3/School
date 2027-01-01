import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'saved_login.dart';

/// Fingerprint or face sign-in. The login is kept in the phone's protected
/// storage and is read only after the person's fingerprint or face is
/// accepted. It lives on this phone only: uninstalling the app loses it.
class BiometricLogin {
  static const _key = 'biometric_login';

  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  BiometricLogin({LocalAuthentication? auth, FlutterSecureStorage? storage})
      : _auth = auth ?? LocalAuthentication(),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  /// This phone has a fingerprint or face set up.
  Future<bool> available() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Exception {
      return false;
    }
  }

  /// Asks for the fingerprint or face. False if it is refused or cancelled.
  Future<bool> verify(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } on Exception {
      return false;
    }
  }

  /// Reading needs no fingerprint: callers ask [verify] first.
  Future<SavedLogin?> read() async {
    try {
      return SavedLogin.fromJson(await _storage.read(key: _key));
    } on Exception {
      // Unreadable storage is treated as nothing saved.
      return null;
    }
  }

  Future<void> save(SavedLogin login) =>
      _storage.write(key: _key, value: login.toJson());

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Exception {
      // Nothing more can be done.
    }
  }
}
