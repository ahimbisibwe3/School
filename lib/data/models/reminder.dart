import 'package:cloud_firestore/cloud_firestore.dart';

/// A person's own reminder (`reminders/{id}`).
class Reminder {
  static const maxLength = 200;

  final String id;
  final String text;
  final DateTime createdAt;

  /// When the phone is notified, or null for no notification.
  final DateTime? remindAt;

  const Reminder({
    required this.id,
    required this.text,
    required this.createdAt,
    this.remindAt,
  });

  factory Reminder.fromMap(String id, Map<String, dynamic> data) => Reminder(
        id: id,
        text: data['text'] as String? ?? '',
        // Just written on this device: no server time yet.
        createdAt:
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        remindAt: (data['remindAt'] as Timestamp?)?.toDate(),
      );
}
