// Firebase options for school-256 (Android, Windows); regenerate with FlutterFire
// CLI.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.windows:
        if (windows.appId.startsWith('REPLACE_')) {
          throw UnsupportedError(
            'The Windows Firebase app is not registered yet. Replace the '
            'REPLACE_ placeholders in firebase_options.dart.',
          );
        }
        return windows;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBhW3HEFwuVCvgcsCQNSvoz7IOAnHpvj_g',
    appId: '1:180370332104:android:000b5683f1c954d4a3c8fd',
    messagingSenderId: '180370332104',
    projectId: 'school-256',
    storageBucket: 'school-256.firebasestorage.app',
  );
  // Windows apps register as web apps, hence `web` in the id.
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAAx-D4TmTgmt65c5O2imKONADHqEWzIs8',
    appId: '1:180370332104:web:6410be96d1605031a3c8fd',
    messagingSenderId: '180370332104',
    projectId: 'school-256',
    authDomain: 'school-256.firebaseapp.com',
    storageBucket: 'school-256.firebasestorage.app',
    measurementId: 'G-TFVCY1XDP9',
  );
}
