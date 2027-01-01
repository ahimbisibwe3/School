import 'package:cloud_firestore/cloud_firestore.dart';

/// Text before an edit (version 1 = original). Owner and log readers only.
class PostVersion {
  final int version;
  final String title;
  final String body;
  final String category;
  final DateTime? eventDate;
  final String? mediaUrl;

  /// When this text was replaced by the next version.
  final DateTime? savedAt;

  const PostVersion({
    required this.version,
    required this.title,
    required this.body,
    required this.category,
    this.eventDate,
    this.mediaUrl,
    this.savedAt,
  });

  factory PostVersion.fromMap(Map<String, dynamic> data) => PostVersion(
        version: (data['version'] as num?)?.toInt() ?? 1,
        title: data['title'] as String? ?? '',
        body: data['body'] as String? ?? '',
        category: data['category'] as String? ?? 'info',
        eventDate: (data['eventDate'] as Timestamp?)?.toDate(),
        mediaUrl: data['mediaUrl'] as String?,
        savedAt: (data['savedAt'] as Timestamp?)?.toDate(),
      );
}
