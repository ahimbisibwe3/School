import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/storage_config.dart';
import '../../firebase_options.dart';
import 'lesson_source.dart';
import 'notification_service.dart';
import 'reminder_sync.dart';

/// Keeps this phone's lesson alerts right when the Registrar changes a
/// timetable: a silent push makes the phone read it again.
class ReminderRefresh {
  static const _ownerKey = 'reminder_owner';

  /// The Worker sends to this topic (worker/src/timetable_changed.js).
  static const topic = 'school_timetable_changes';

  /// Remembers whose lessons this phone reminds about and follows changes.
  static Future<void> remember(LessonOwner owner) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _ownerKey,
        jsonEncode({
          'tutorId': owner.tutorId,
          'programme': owner.programme,
          'year': owner.year,
          'semester': owner.semester,
        }),
      );
      if (NotificationService.isSupported) {
        await FirebaseMessaging.instance.subscribeToTopic(topic);
      }
    } catch (_) {
      // Alerts are still set each time the app opens.
    }
  }

  /// On sign-out.
  static Future<void> forget() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_ownerKey);
      if (NotificationService.isSupported) {
        await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      }
    } catch (_) {}
  }

  /// Reads the timetable and calendar again and resets the alerts.
  static Future<void> replan() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_ownerKey);
    if (saved == null) return;
    final map = jsonDecode(saved) as Map<String, dynamic>;
    final tutorId = map['tutorId'] as String?;
    final owner = tutorId != null
        ? LessonOwner.tutor(tutorId)
        : LessonOwner.student(
            programme: map['programme'] as String,
            year: map['year'] as int,
            semester: map['semester'] as int,
          );
    await ReminderSync.apply(
      lessons: await lessonsFor(owner),
      events: await ReminderSync.events(),
      student: owner.isStudent,
      ask: false,
    );
  }

  /// Tells every phone that a timetable or the calendar changed. Best effort:
  /// a phone that misses it catches up when the app is next opened.
  static Future<void> announce() async {
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token == null) return;
      await http.post(
        Uri.parse('${StorageConfig.baseUrl}/notifications/timetable-changed'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}

/// Runs for a push that arrives while the app is closed or in the background.
@pragma('vm:entry-point')
Future<void> reminderBackgroundHandler(RemoteMessage message) async {
  if (message.data['refresh'] != 'timetable') return;
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // The saved sign-in takes a moment to come back.
  final user = await FirebaseAuth.instance.authStateChanges().first;
  if (user != null) await ReminderRefresh.replan();
}
