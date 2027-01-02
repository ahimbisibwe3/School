import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app.dart';
import 'data/services/local_data_cleaner.dart';
import 'data/services/notification_service.dart';
import 'data/services/reminder_refresh.dart';
import 'data/services/session_guard.dart';
import 'firebase_options.dart';
import 'widgets/profile/pick_photo.dart';

/// Entry point; Firebase init failure is non-fatal so the app still opens.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Resets lesson alerts when a timetable changes while the app is closed.
    if (NotificationService.isSupported) {
      FirebaseMessaging.onBackgroundMessage(reminderBackgroundHandler);
    }
    // Keep data on the device for offline use (1 GB cache).
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: 1024 * 1024 * 1024,
    );
    // A person who signed out last time leaves nothing saved behind.
    await LocalDataCleaner.clearSavedRecordsIfPending();
    // A session that ran out while the app was closed (a restart, or an hour
    // unused) ends before any signed-in screen shows.
    await SessionGuard.enforceAtLaunch();
  } catch (e) {
    debugPrint('Firebase.initializeApp() failed — app will run without '
        'Firebase services: $e');
  }

  // A camera photo taken just before Android closed the app is kept for the
  // next photo choice instead of vanishing.
  await recoverLostPhoto();

  runApp(const SchoolApp());
}
