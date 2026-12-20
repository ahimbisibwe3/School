import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_api.dart';

/// FCM device side only; choosing recipients and sending belong on a server.
class NotificationService {
  /// No FCM on Windows or Linux; check first.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  final FirebaseMessaging _messaging;
  NotificationApi? _api;
  StreamSubscription<String>? _tokenRefreshSubscription;

  NotificationService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  /// Ask permission.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  /// Device token.
  Future<String?> getToken() => _messaging.getToken();

  /// Registers this signed-in staff/tutor device with the Worker.
  Future<void> registerDevice() async {
    if (!isSupported || !await requestPermission()) return;
    final token = await getToken();
    if (token == null) return;

    _api ??= NotificationApi();
    await _api!.registerDevice(token);
    _tokenRefreshSubscription ??= onTokenRefresh.listen((next) {
      _api?.registerDevice(next).catchError((_) {});
    });
  }

  Future<void> unregisterDevice() async {
    if (!isSupported) return;
    final token = await getToken();
    if (token != null) {
      final api = NotificationApi();
      try {
        await api.unregisterDevice(token);
      } finally {
        api.close();
      }
    }
    await dispose();
  }

  Future<void> dispose() async {
    await _tokenRefreshSubscription?.cancel();
    _api?.close();
    _api = null;
  }

  /// Re-save on refresh.
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  /// Foreground only; background needs a handler in main.dart.
  Stream<RemoteMessage> get onForegroundMessage =>
      FirebaseMessaging.onMessage;

  /// Notification tapped.
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();
}
