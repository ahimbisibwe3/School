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
    if (!mounted) return;
    final title = message.notification?.title ?? 'New notification';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(title)));
  }

  void _openNotices() {
    if (mounted) context.push(AppRoutes.notices);
  }

  Future<void> _openInitialNotification() async {
    final message = await _notificationService.getInitialMessage();
    if (message == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _openNotices());
  }
}
