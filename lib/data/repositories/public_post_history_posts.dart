part of 'public_post_history.dart';

extension PublicPostHistoryRepositoryPosts on PublicPostHistoryRepository {
  CollectionReference<Map<String, dynamic>> get _posts =>
      _firestore.collection('public_posts');

  String _uid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  /// Edit own text, saving the old version in the same batch.
  Future<void> edit(
    PublicPost post, {
    required String title,
    required String body,
    required PublicCategory category,
    DateTime? eventDate,
    String? mediaUrl,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _uid();
    final ref = _posts.doc(post.id);
    final hasMedia = mediaUrl != null && mediaUrl.isNotEmpty;
    try {
      final batch = _firestore.batch();
      batch.set(ref.collection('versions').doc('${post.version}'), {
        'title': post.title,
        'body': post.body,
        'category': post.category.name,
        if (post.eventDate != null)
          'eventDate': Timestamp.fromDate(post.eventDate!),
        if (post.mediaUrl != null && post.mediaUrl!.isNotEmpty)
          'mediaUrl': post.mediaUrl,
        'version': post.version,
        'savedAt': FieldValue.serverTimestamp(),
        'savedBy': uid,
      });
      batch.update(ref, {
        'title': title,
        'body': body,
        'category': category.name,
        'eventDate': eventDate == null
            ? FieldValue.delete()
            : Timestamp.fromDate(eventDate),
        'mediaUrl': hasMedia ? mediaUrl : FieldValue.delete(),
        'version': post.version + 1,
        'editedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// Owner delete: hidden, kept in the log.
  Future<void> hide(String postId) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _posts.doc(postId).update({
        'status': PostStatus.deleted.name,
        'deletedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// Principal level removal, with a notice to the owner.
  Future<void> remove(
    PublicPost post, {
    required String adminName,
    String reason = '',
  }) =>
      removeById(
        postId: post.id,
        authorId: post.authorId,
        postTitle: post.title,
        adminName: adminName,
        reason: reason,
      );
}
