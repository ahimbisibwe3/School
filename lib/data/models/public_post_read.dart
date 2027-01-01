part of 'public_post.dart';

PublicPost _postFromFirestore(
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
