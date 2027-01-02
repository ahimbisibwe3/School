part of 'tutor_dashboard_screen.dart';

extension _TutorDashboardScreenStateRegisterNotificationDevice on _TutorDashboardScreenState {
  Future<void> _registerNotificationDevice() async {
    try {
      await _notificationService.registerDevice();
    } catch (_) {
      // Push is optional; the in-app notice list remains available.
    }
  }

  void _showPushAlert(RemoteMessage message) {
    // A silent timetable refresh is not a memo.
    if (!mounted || message.data['refresh'] != null) return;
    final title = message.notification?.title ?? 'New memo';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(title)));
  }

  void _openNotices(RemoteMessage? message) {
    if (mounted) openNoticeFromPush(context, message);
  }

  Future<void> _openInitialNotification() async {
    final message = await _notificationService.getInitialMessage();
    if (message == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _openNotices(message));
  }
}
