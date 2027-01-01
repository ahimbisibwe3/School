import '../../data/services/notification_api.dart';

/// Tells the other Directors what just happened. Best effort: the action itself
/// has already been saved, so a failure here changes nothing.
Future<void> tellDirectors(String event, String id) async {
  final api = NotificationApi();
  try {
    await api.directorEvent(event: event, proposalId: id);
  } catch (_) {
    // The change still shows on the Directors' screens.
  } finally {
    api.close();
  }
}
