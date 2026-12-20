import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

part 'public_post_public_category_info.dart';
part 'public_post_is_published.dart';

/// [name] is stored; must match the rules.
enum PublicCategory {
  announcement,
  event,
  sports,
  graduation,
  performance,
  gallery,
  info,
}

/// published: public. pending: old tutor post. archived: withdrawn. deleted: by
/// owner. removed: by Principal level. Nothing is erased.
enum PostStatus { published, pending, archived, deleted, removed }

class PublicPost {
  final String id;
  final String title;
  final String body;
  final PublicCategory category;
  final String authorId;
  final String authorName;

  /// principal, deputyPrincipal, registrar, bursar, staffMember or tutor.
  final String authorRole;
  final PostStatus status;
  final DateTime? createdAt;

  /// Set for calendar events.
  final DateTime? eventDate;

  /// A picture link, only on posts made before files could be uploaded.
  final String? imageUrl;

  /// A link to a video or audio recording.
  final String? mediaUrl;

  /// Names of the uploaded pictures and documents.
  final List<String> attachments;

  /// 1 for a post never edited; each edit adds one.
  final int version;
  final DateTime? editedAt;

  /// Set when the Principal or Deputy removed the post.
  final String? removedByName;
  final DateTime? removedAt;
  final String? removedReason;

  const PublicPost({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.status,
    this.createdAt,
    this.eventDate,
    this.imageUrl,
    this.mediaUrl,
    this.attachments = const [],
    this.version = 1,
    this.editedAt,
    this.removedByName,
    this.removedAt,
    this.removedReason,
  });

  /// Whether the app can show this file as a picture (it cannot show HEIC).
  static bool isPicture(String fileName) =>
      RegExp(r'\.(jpe?g|png)$', caseSensitive: false).hasMatch(fileName);

  static String filePath(String authorId, String postId, String fileName) =>
      'public/$authorId/$postId/$fileName';

  String pathOf(String fileName) => filePath(authorId, id, fileName);

  List<String> get pictures => attachments.where(isPicture).toList();

  List<String> get documents =>
      attachments.where((name) => !isPicture(name)).toList();

  factory PublicPost.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;

    // Unknown category -> general; unknown status -> hidden.
    final category = PublicCategory.values.firstWhere(
      (c) => c.name == data['category'],
      orElse: () => PublicCategory.info,
    );
    final status = PostStatus.values.firstWhere(
      (s) => s.name == data['status'],
      orElse: () => PostStatus.archived,
    );

    return PublicPost(
      id: doc.id,
      title: (data['title'] as String?) ?? '',
      body: (data['body'] as String?) ?? '',
      category: category,
      authorId: (data['authorId'] as String?) ?? '',
      authorName: (data['authorName'] as String?) ?? 'School',
      authorRole: (data['authorRole'] as String?) ?? '',
      status: status,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      eventDate: (data['eventDate'] as Timestamp?)?.toDate(),
      imageUrl: data['imageUrl'] as String?,
      mediaUrl: data['mediaUrl'] as String?,
      attachments: (data['attachments'] as List?)?.whereType<String>().toList() ??
          const [],
      version: (data['version'] as num?)?.toInt() ?? 1,
      editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
      removedByName: data['removedByName'] as String?,
      removedAt: (data['removedAt'] as Timestamp?)?.toDate(),
      removedReason: data['removedReason'] as String?,
    );
  }
}
