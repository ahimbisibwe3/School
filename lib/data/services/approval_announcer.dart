import 'notification_api.dart';

/// Best effort: a failed alert never undoes the saved change.
Future<bool> announceApproval(String event, String id) async {
  NotificationApi? api;
  try {
    api = NotificationApi();
    await api.approvalEvent(event, id);
    return true;
  } catch (_) {
    return false;
  } finally {
    api?.close();
  }
}
