import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';

part 'notification_api_close.dart';
part 'notification_api_headers.dart';
part 'notification_api_placements.dart';
part 'notification_api_stock.dart';

class NotificationRecipient {
  final String uid;
  final String name;
  final String role;

  const NotificationRecipient({
    required this.uid,
    required this.name,
    required this.role,
  });

  factory NotificationRecipient.fromJson(Map<String, dynamic> json) =>
      NotificationRecipient(
        uid: json['uid'] as String,
        name: json['name'] as String,
        role: json['role'] as String,
      );
}

/// Authenticated client for the Worker's staff/tutor notification endpoints.
class NotificationApi {
  final http.Client _client;
  final FirebaseAuth _auth;
  final String _baseUrl;

  NotificationApi({
    http.Client? client,
    FirebaseAuth? auth,
    String baseUrl = StorageConfig.baseUrl,
  })  : _client = client ?? http.Client(),
        _auth = auth ?? FirebaseAuth.instance,
        _baseUrl = baseUrl;
}
