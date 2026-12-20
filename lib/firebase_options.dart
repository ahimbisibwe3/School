// Firebase options for configsch-app (Android, Windows); regenerate with FlutterFire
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
    apiKey: 'configsch-api-key',
    appId: 'configsch-app-id',
    messagingSenderId: 'configsch-sender-id',
    projectId: 'configsch-app',
    storageBucket: 'configsch-app.firebasestorage.app',
  );
  // Windows apps register as web apps, hence `web` in the id.
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'configsch-api-key',
    appId: 'configsch-app-id',
    messagingSenderId: 'configsch-sender-id',
    projectId: 'configsch-app',
    authDomain: 'configsch-app.firebaseapp.com',
    storageBucket: 'configsch-app.firebasestorage.app',
    measurementId: 'configsch-measurement-id',
  );
}
