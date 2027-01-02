import 'auth_service.dart';
import 'lesson_alarm_service.dart';
import 'reminder_refresh.dart';
import 'local_data_cleaner.dart';
import 'notification_service.dart';
import 'student_topics.dart';

/// Everything a sign-out does, in order. Each step that talks to the network
/// is bounded, so a bad connection never keeps the person signed in.
Future<void> signOutSteps(AuthService authService, {String? uid}) async {
  try {
    await StudentTopics.clear().timeout(const Duration(seconds: 5));
  } catch (_) {
    // Sign-out must still succeed.
  }
  try {
    // A borrowed phone keeps no lesson alarms of the person who left.
    await ReminderRefresh.forget().timeout(const Duration(seconds: 5));
    await LessonAlarmService.cancelAll().timeout(const Duration(seconds: 5));
  } catch (_) {
    // Sign-out must still succeed.
  }
  try {
    // Offline, this must not hold the sign-out.
    await NotificationService()
        .unregisterDevice()
        .timeout(const Duration(seconds: 5));
  } catch (_) {
    // Sign-out must still succeed if push-token cleanup is unavailable.
  }
  // Changes saved offline belong to this person's queue: send them before
  // signing out, or keep the saved records if they cannot be sent now.
  final sent = await LocalDataCleaner.pendingWritesSent();
  await authService.signOut();
  await LocalDataCleaner.afterSignOut(uid: uid, keepRecords: !sent);
}
